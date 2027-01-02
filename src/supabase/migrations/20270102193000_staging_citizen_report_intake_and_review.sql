-- Citizen Portal secure intake and State Overwatch review workflow (staging).
-- Public visitors submit only through the server-side Edge Function. Raw reporter
-- contact details remain in the private queue until a future approved disclosure flow.

create table if not exists private.citizen_report_intake (
  id uuid primary key default gen_random_uuid(),
  idempotency_key uuid not null unique,
  reference_code text not null unique,
  reporter_phone text not null,
  reporter_display_name text,
  anonymous boolean not null default false,
  incident_type text not null,
  description text not null,
  written_address text not null,
  lga_text text,
  latitude numeric,
  longitude numeric,
  gps_accuracy_m numeric,
  gps_captured_at timestamptz,
  candidate_command_id uuid references public.command(id) on delete restrict,
  candidate_division_id uuid references public.division(id) on delete restrict,
  candidate_boundary_dataset_version text,
  candidate_source text not null default 'none'
    check (candidate_source in ('gps_polygon','address_text','none')),
  routing_status text not null default 'unresolved'
    check (routing_status in ('gps_boundary_candidate','address_candidate','gps_low_accuracy','unresolved','confirmed')),
  review_status text not null default 'pending'
    check (review_status in ('pending','confirmed','rejected')),
  review_required boolean not null default true,
  review_note text,
  confirmed_command_id uuid references public.command(id) on delete restrict,
  confirmed_division_id uuid references public.division(id) on delete restrict,
  reviewed_by uuid references auth.users(id) on delete restrict,
  reviewed_at timestamptz,
  incident_id uuid references public.incident(id) on delete restrict,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint citizen_report_gps_pair check ((latitude is null) = (longitude is null)),
  constraint citizen_report_latitude_range check (latitude is null or latitude between -90 and 90),
  constraint citizen_report_longitude_range check (longitude is null or longitude between -180 and 180),
  constraint citizen_report_gps_accuracy check (gps_accuracy_m is null or gps_accuracy_m > 0)
);

create index if not exists citizen_report_pending_created_idx
  on private.citizen_report_intake (created_at desc)
  where review_status = 'pending';
create index if not exists citizen_report_candidate_command_idx
  on private.citizen_report_intake (candidate_command_id, created_at desc);

create table if not exists private.citizen_report_rate_limit (
  fingerprint text not null,
  window_start timestamptz not null,
  hit_count integer not null default 0 check (hit_count >= 0),
  primary key (fingerprint, window_start)
);

create table if not exists private.citizen_report_event (
  id uuid primary key default gen_random_uuid(),
  intake_id uuid not null references private.citizen_report_intake(id) on delete restrict,
  actor_user_id uuid references auth.users(id) on delete restrict,
  event_type text not null check (event_type in ('received','confirmed','rejected')),
  previous_status text,
  next_status text,
  reason_code text,
  event_details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create or replace function private.prevent_citizen_report_event_mutation()
returns trigger
language plpgsql
set search_path = ''
as $function$
begin
  raise exception using errcode = '55000', message = 'Citizen report audit history is append-only';
end;
$function$;

drop trigger if exists citizen_report_event_no_update on private.citizen_report_event;
create trigger citizen_report_event_no_update
before update or delete on private.citizen_report_event
for each row execute function private.prevent_citizen_report_event_mutation();

alter table private.citizen_report_intake enable row level security;
alter table private.citizen_report_rate_limit enable row level security;
alter table private.citizen_report_event enable row level security;
revoke all on private.citizen_report_intake from public, anon, authenticated;
revoke all on private.citizen_report_rate_limit from public, anon, authenticated;
revoke all on private.citizen_report_event from public, anon, authenticated;
grant all on private.citizen_report_intake to service_role;
grant all on private.citizen_report_rate_limit to service_role;
grant select, insert on private.citizen_report_event to service_role;
revoke update, delete on private.citizen_report_event from service_role;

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

create or replace function public.list_citizen_report_queue()
returns table (
  intake_id uuid,
  reference_code text,
  incident_type text,
  description text,
  written_address text,
  lga_text text,
  anonymous boolean,
  reporter_display_name text,
  reporter_phone text,
  latitude numeric,
  longitude numeric,
  gps_accuracy_m numeric,
  gps_captured_at timestamptz,
  candidate_command_id uuid,
  candidate_command_name text,
  candidate_division_id uuid,
  candidate_division_name text,
  candidate_source text,
  routing_status text,
  created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $function$
declare
  v_actor uuid := auth.uid();
begin
  if v_actor is null or not exists (
    select 1 from public.profiles p
    where p.id = v_actor and p.read_only = false
      and (p.role = 'admin' or p.authority_level = 'state_overwatch')
  ) then
    raise exception using errcode = '42501', message = 'State Overwatch review authority required';
  end if;

  return query
  select i.id,i.reference_code,i.incident_type,i.description,i.written_address,i.lga_text,
    i.anonymous,i.reporter_display_name,i.reporter_phone,i.latitude,i.longitude,
    i.gps_accuracy_m,i.gps_captured_at,i.candidate_command_id,c.name,
    i.candidate_division_id,d.name,i.candidate_source,i.routing_status,i.created_at
  from private.citizen_report_intake i
  left join public.command c on c.id=i.candidate_command_id
  left join public.division d on d.id=i.candidate_division_id
  where i.review_status='pending'
  order by i.created_at desc
  limit 200;
end;
$function$;

create or replace function public.confirm_citizen_report(
  p_intake_id uuid,
  p_command_id uuid,
  p_department text default 'Operations',
  p_priority text default 'Medium',
  p_review_note text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_actor uuid := auth.uid();
  v_intake private.citizen_report_intake%rowtype;
  v_command record;
  v_incident_id uuid;
begin
  if v_actor is null or not exists (
    select 1 from public.profiles p
    where p.id=v_actor and p.read_only=false
      and (p.role='admin' or p.authority_level='state_overwatch')
  ) then
    raise exception using errcode='42501',message='State Overwatch review authority required';
  end if;
  if p_department not in ('Admin','Intelligence','Operations')
     or p_priority not in ('Low','Medium','High','Critical') then
    raise exception using errcode='22023',message='Invalid department or priority';
  end if;
  if p_review_note is not null and length(p_review_note)>500 then
    raise exception using errcode='22023',message='Review note must not exceed 500 characters';
  end if;

  select * into v_intake from private.citizen_report_intake
  where id=p_intake_id for update;
  if not found or v_intake.review_status<>'pending' then
    raise exception using errcode='22023',message='Pending citizen report was not found';
  end if;

  select c.id,c.name,c.division_id,d.name as division_name
    into v_command
  from public.command c join public.division d on d.id=c.division_id
  where c.id=p_command_id;
  if not found then
    raise exception using errcode='22023',message='Select a valid Command';
  end if;
  if (v_intake.candidate_command_id is null or p_command_id <> v_intake.candidate_command_id)
     and nullif(btrim(p_review_note),'') is null then
    raise exception using errcode='22023',message='A review note is required when overriding or manually assigning the GPS/address candidate';
  end if;

  insert into public.incident(
    title,type,priority,description,location,latitude,longitude,lga,state,
    incident_date,status,department,source,anonymous,division_id,command_id,
    created_by,gps_captured,gps_accuracy_m,routing_method,routing_confirmed,
    routing_note,address_command_id,gps_candidate_command_id,gps_candidate_division_id
  ) values (
    'Citizen report — ' || v_intake.incident_type,
    v_intake.incident_type,p_priority,v_intake.description,v_intake.written_address,
    v_intake.latitude,v_intake.longitude,v_intake.lga_text,'Lagos',
    v_intake.created_at,'Reported',p_department,'Citizen',v_intake.anonymous,
    v_command.division_id,v_command.id,v_actor,
    (v_intake.latitude is not null),v_intake.gps_accuracy_m,
    case
      when v_intake.candidate_source='gps_polygon' then 'gps_reviewed'
      when v_intake.latitude is not null then 'gps_manual_review'
      else 'manual_review'
    end,
    true,
    coalesce(
      nullif(btrim(p_review_note),''),
      case
        when v_intake.candidate_source='gps_polygon' then 'State Overwatch confirmed the GPS boundary candidate for ' || v_command.name || ' Command.'
        when v_intake.latitude is not null then 'GPS coordinates were preserved; State Overwatch manually confirmed ' || v_command.name || ' Command because no validated polygon match was available.'
        else 'GPS was unavailable; State Overwatch manually confirmed ' || v_command.name || ' Command from the written address.'
      end
    ),
    case when v_intake.candidate_source='address_text' then v_intake.candidate_command_id else null end,
    case when v_intake.candidate_source='gps_polygon' then v_intake.candidate_command_id else null end,
    case when v_intake.candidate_source='gps_polygon' then v_intake.candidate_division_id else null end
  ) returning id into v_incident_id;

  update private.citizen_report_intake
  set review_status='confirmed',review_required=false,
      confirmed_command_id=v_command.id,confirmed_division_id=v_command.division_id,
      reviewed_by=v_actor,reviewed_at=now(),incident_id=v_incident_id,
      review_note=coalesce(nullif(btrim(p_review_note),''),'Confirmed by State Overwatch'),
      updated_at=now(),routing_status='confirmed'
  where id=v_intake.id;

  insert into private.citizen_report_event(
    intake_id,actor_user_id,event_type,previous_status,next_status,reason_code,event_details
  ) values (
    v_intake.id,v_actor,'confirmed','pending','confirmed','state_overwatch_location_confirmed',
    jsonb_build_object('incident_id',v_incident_id,'command_id',v_command.id,
      'division_id',v_command.division_id,'department',p_department)
  );

  insert into public.notification(
    title,message,type,channel,is_emergency_broadcast,delivery_status,
    audience_level,audience_division_id,created_by
  ) values (
    'Citizen report assigned to Division',
    v_intake.reference_code || ' confirmed for ' || v_command.division_name || ' Division.',
    'Incident','In-App',false,'Pending','Division',v_command.division_id,v_actor
  );
  insert into public.notification(
    title,message,type,channel,is_emergency_broadcast,delivery_status,
    audience_level,audience_division_id,audience_command_id,created_by
  ) values (
    'New citizen incident assigned',
    v_intake.reference_code || ' confirmed for ' || v_command.name || ' Command.',
    'Incident','In-App',false,'Pending','Command',v_command.division_id,v_command.id,v_actor
  );

  return jsonb_build_object(
    'status','confirmed','reference',v_intake.reference_code,
    'incident_id',v_incident_id,'command_id',v_command.id,'division_id',v_command.division_id
  );
end;
$function$;
create or replace function public.reject_citizen_report(
  p_intake_id uuid,
  p_reason_code text,
  p_review_note text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_actor uuid := auth.uid();
  v_intake private.citizen_report_intake%rowtype;
begin
  if v_actor is null or not exists (
    select 1 from public.profiles p
    where p.id=v_actor and p.read_only=false
      and (p.role='admin' or p.authority_level='state_overwatch')
  ) then
    raise exception using errcode='42501',message='State Overwatch review authority required';
  end if;
  if p_reason_code not in ('duplicate','spam','false_report','outside_jurisdiction','other')
     or (p_reason_code='other' and nullif(btrim(p_review_note),'') is null)
     or (p_review_note is not null and length(p_review_note)>500) then
    raise exception using errcode='22023',message='A valid rejection reason is required';
  end if;

  select * into v_intake from private.citizen_report_intake
  where id=p_intake_id for update;
  if not found or v_intake.review_status<>'pending' then
    raise exception using errcode='22023',message='Pending citizen report was not found';
  end if;

  update private.citizen_report_intake
  set review_status='rejected',review_required=false,reviewed_by=v_actor,
      reviewed_at=now(),review_note=coalesce(nullif(btrim(p_review_note),''),p_reason_code),
      updated_at=now()
  where id=v_intake.id;

  insert into private.citizen_report_event(
    intake_id,actor_user_id,event_type,previous_status,next_status,reason_code,event_details
  ) values (
    v_intake.id,v_actor,'rejected','pending','rejected',p_reason_code,
    jsonb_build_object('review_note',p_review_note)
  );

  return jsonb_build_object('status','rejected','reference',v_intake.reference_code);
end;
$function$;

revoke all on function public.submit_citizen_report_secure(uuid,text,text,boolean,text,text,text,text,numeric,numeric,numeric,timestamptz,text,text) from public,anon,authenticated;
grant execute on function public.submit_citizen_report_secure(uuid,text,text,boolean,text,text,text,text,numeric,numeric,numeric,timestamptz,text,text) to service_role;
revoke all on function public.list_citizen_report_queue() from public,anon;
grant execute on function public.list_citizen_report_queue() to authenticated;
revoke all on function public.confirm_citizen_report(uuid,uuid,text,text,text) from public,anon;
grant execute on function public.confirm_citizen_report(uuid,uuid,text,text,text) to authenticated;
revoke all on function public.reject_citizen_report(uuid,text,text) from public,anon;
grant execute on function public.reject_citizen_report(uuid,text,text) to authenticated;

comment on table private.citizen_report_intake is
  'Private citizen-originated incident intake queue. Contact details are withheld from Command incident records until a separately authorised disclosure workflow exists.';
comment on function public.submit_citizen_report_secure(uuid,text,text,boolean,text,text,text,text,numeric,numeric,numeric,timestamptz,text,text) is
  'Service-role-only citizen submission endpoint called by the staging citizen-report Edge Function; applies validation, rate limits and GPS polygon candidate matching.';
comment on function public.list_citizen_report_queue() is
  'State Overwatch and Super Admin only: returns pending citizen reports for location review.';
comment on function public.confirm_citizen_report(uuid,uuid,text,text,text) is
  'State Overwatch and Super Admin only: confirms the operational Command and creates a scoped incident record.';
