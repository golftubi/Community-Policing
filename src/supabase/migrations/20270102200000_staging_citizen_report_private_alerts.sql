-- Keep new citizen intake alerts private to State Overwatch and Super Admin recipients.
create or replace function public.submit_citizen_report_secure(
  p_idempotency_key uuid,
  p_reporter_phone text,
  p_display_name text,
  p_anonymous boolean,
  p_category text,
  p_description text,
  p_written_address text,
  p_lga text,
  p_latitude numeric,
  p_longitude numeric,
  p_gps_accuracy_m numeric,
  p_gps_captured_at timestamptz,
  p_ip_fingerprint text,
  p_phone_fingerprint text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_existing private.citizen_report_intake%rowtype;
  v_ip_hits integer;
  v_phone_hits integer;
  v_window timestamptz := date_trunc('hour', now());
  v_reference text;
  v_candidate_command uuid;
  v_candidate_division uuid;
  v_candidate_source text := 'none';
  v_routing_status text := 'unresolved';
  v_dataset_version text;
  v_text text;
  v_intake_id uuid;
begin
  if p_idempotency_key is null then
    raise exception using errcode = '22023', message = 'Submission reference is required';
  end if;
  if p_reporter_phone is null or length(btrim(p_reporter_phone)) < 7 or length(p_reporter_phone) > 32 then
    raise exception using errcode = '22023', message = 'A valid contact phone number is required';
  end if;
  if p_category is null or p_category not in (
    'Robbery','Assault','Burglary','Homicide','Traffic Accident','Kidnapping',
    'Cybercrime','Public Disturbance','Drug Offense','Firearm Incident',
    'Missing Person','Other'
  ) then
    raise exception using errcode = '22023', message = 'Select a valid incident category';
  end if;
  if p_description is null or length(btrim(p_description)) < 10 or length(p_description) > 5000 then
    raise exception using errcode = '22023', message = 'Incident description must be between 10 and 5000 characters';
  end if;
  if p_written_address is null or length(btrim(p_written_address)) < 5 or length(p_written_address) > 500 then
    raise exception using errcode = '22023', message = 'A written address or landmark is required';
  end if;
  if p_latitude is null <> (p_longitude is null) then
    raise exception using errcode = '22023', message = 'Latitude and longitude must be supplied together';
  end if;
  if p_latitude is not null and (p_gps_captured_at is null or p_gps_accuracy_m is null) then
    raise exception using errcode = '22023', message = 'GPS capture time and accuracy are required with coordinates';
  end if;
  if p_latitude is null and (p_gps_captured_at is not null or p_gps_accuracy_m is not null) then
    raise exception using errcode = '22023', message = 'GPS accuracy and capture time require coordinates';
  end if;
  if p_latitude is not null and (p_latitude not between -90 and 90 or p_longitude not between -180 and 180 or p_gps_accuracy_m <= 0) then
    raise exception using errcode = '22023', message = 'GPS coordinates or accuracy are invalid';
  end if;
  if p_ip_fingerprint is null or p_ip_fingerprint !~ '^[0-9a-f]{64}$'
     or p_phone_fingerprint is null or p_phone_fingerprint !~ '^[0-9a-f]{64}$' then
    raise exception using errcode = '22023', message = 'Submission security validation failed';
  end if;

  select * into v_existing
  from private.citizen_report_intake
  where idempotency_key = p_idempotency_key;
  if found then
    if v_existing.reporter_phone is distinct from btrim(p_reporter_phone)
       or v_existing.incident_type is distinct from p_category
       or v_existing.description is distinct from btrim(p_description)
       or v_existing.written_address is distinct from btrim(p_written_address)
       or v_existing.latitude is distinct from p_latitude
       or v_existing.longitude is distinct from p_longitude then
      raise exception using errcode = '22023', message = 'Submission reference was already used for different report details';
    end if;
    return jsonb_build_object(
      'status','received','reference',v_existing.reference_code,
      'routing_status',v_existing.routing_status,
      'candidate_source',v_existing.candidate_source,
      'candidate_command_id',v_existing.candidate_command_id,
      'candidate_division_id',v_existing.candidate_division_id,
      'gps_captured',(v_existing.latitude is not null)
    );
  end if;

  insert into private.citizen_report_rate_limit(fingerprint,window_start,hit_count)
  values ('ip:' || p_ip_fingerprint,v_window,1)
  on conflict (fingerprint,window_start)
  do update set hit_count = private.citizen_report_rate_limit.hit_count + 1
  returning hit_count into v_ip_hits;

  insert into private.citizen_report_rate_limit(fingerprint,window_start,hit_count)
  values ('phone:' || p_phone_fingerprint,v_window,1)
  on conflict (fingerprint,window_start)
  do update set hit_count = private.citizen_report_rate_limit.hit_count + 1
  returning hit_count into v_phone_hits;

  delete from private.citizen_report_rate_limit where window_start < now() - interval '48 hours';

  if v_ip_hits > 5 or v_phone_hits > 3 then
    return jsonb_build_object('status','rate_limited','message','Too many reports from this device or phone. Please try again later.');
  end if;

  -- GPS is the primary routing signal. Use only a point-in-polygon match from
  -- an active boundary dataset. Never assign a Command from a nearest-centroid guess.
  if p_latitude is not null and p_gps_accuracy_m <= 250 then
    select cb.command_id, c.division_id, bd.version
      into v_candidate_command, v_candidate_division, v_dataset_version
    from private.command_boundary cb
    join private.boundary_dataset bd on bd.id = cb.dataset_id and bd.status = 'active'
    join public.command c on c.id = cb.command_id
    where extensions.ST_Covers(
      cb.boundary,
      extensions.ST_SetSRID(extensions.ST_Point(p_longitude::float8,p_latitude::float8),4326)
    )
    order by
      case when c.type = 'Local Council Development Area' then 0 else 1 end,
      extensions.ST_Area(cb.boundary) asc
    limit 1;
    if v_candidate_command is not null then
      v_candidate_source := 'gps_polygon';
      v_routing_status := 'gps_boundary_candidate';
    end if;
  elsif p_latitude is not null then
    v_routing_status := 'gps_low_accuracy';
  end if;

  -- Written address may be retained as a cross-check or a fallback candidate.
  -- It is never represented as a GPS-confirmed route.
  if v_candidate_command is null then
    v_text := lower(coalesce(p_lga,'') || ' ' || btrim(p_written_address));
    select c.id,c.division_id
      into v_candidate_command,v_candidate_division
    from public.command c
    where position(lower(c.name) in v_text) > 0
    order by length(c.name) desc
    limit 1;
    if v_candidate_command is not null then
      v_candidate_source := 'address_text';
      if p_latitude is null then
        v_routing_status := 'address_candidate';
      elsif p_gps_accuracy_m <= 250 then
        v_routing_status := 'unresolved';
      end if;
    end if;
  end if;

  v_reference := 'CP-' || upper(substr(encode(extensions.gen_random_bytes(6),'hex'),1,10));

  insert into private.citizen_report_intake (
    idempotency_key,reference_code,reporter_phone,reporter_display_name,anonymous,
    incident_type,description,written_address,lga_text,latitude,longitude,
    gps_accuracy_m,gps_captured_at,candidate_command_id,candidate_division_id,
    candidate_boundary_dataset_version,candidate_source,routing_status
  ) values (
    p_idempotency_key,v_reference,btrim(p_reporter_phone),
    case when coalesce(p_anonymous,false) then null else nullif(btrim(p_display_name),'') end,
    coalesce(p_anonymous,false),p_category,btrim(p_description),btrim(p_written_address),
    nullif(btrim(p_lga),''),p_latitude,p_longitude,p_gps_accuracy_m,p_gps_captured_at,
    v_candidate_command,v_candidate_division,v_dataset_version,v_candidate_source,v_routing_status
  ) returning id into v_intake_id;

  insert into private.citizen_report_event(
    intake_id,event_type,next_status,reason_code,event_details
  ) values (
    v_intake_id,'received','pending','citizen_portal_submission',
    jsonb_build_object('gps_captured',p_latitude is not null,'gps_accuracy_m',p_gps_accuracy_m,
      'candidate_source',v_candidate_source,'routing_status',v_routing_status)
  );

  insert into public.notification(
    user_id,title,message,type,channel,is_emergency_broadcast,delivery_status,created_by
  )
  select p.id::text,
    'New Citizen Portal report',
    v_reference || ' received. ' ||
      case when v_candidate_command is not null then 'Provisional location candidate recorded; State Overwatch review is required.'
           when p_latitude is not null then 'GPS captured but no validated Command boundary match is available; State Overwatch review is required.'
           else 'GPS unavailable; State Overwatch must verify the written address.' end,
    'Incident','In-App',false,'Pending',null
  from public.profiles p
  where p.role='admin' or p.authority_level='state_overwatch';

  return jsonb_build_object(
    'status','received','reference',v_reference,
    'routing_status',v_routing_status,'candidate_source',v_candidate_source,
    'candidate_command_id',v_candidate_command,'candidate_division_id',v_candidate_division,
    'gps_captured',(p_latitude is not null)
  );
end;
$function$;


