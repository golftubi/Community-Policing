-- Preserve GPS evidence, but never auto-assign a Command from centroids or text.
alter table public.incident
  add column if not exists gps_candidate_command_id uuid references public.command(id) on delete restrict,
  add column if not exists gps_candidate_division_id uuid references public.division(id) on delete restrict;

create index if not exists incident_gps_candidate_command_idx
  on public.incident(gps_candidate_command_id)
  where gps_candidate_command_id is not null;

create index if not exists incident_gps_candidate_division_idx
  on public.incident(gps_candidate_division_id)
  where gps_candidate_division_id is not null;

create or replace function private.route_incident()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_txt text;
  v_addr_id uuid;
  v_addr_name text;
  v_gps_id uuid;
  v_gps_name text;
  v_gps_div uuid;
  v_dataset_version text;
begin
  new.gps_captured := (new.latitude is not null and new.longitude is not null);

  -- Explicit Command selection is authoritative only when supplied by the
  -- scoped review workflow. Derive its Division rather than trusting the client.
  if new.command_id is not null then
    select c.division_id into new.division_id
    from public.command c where c.id = new.command_id;
    new.routing_method := coalesce(new.routing_method, 'manual_review');
    new.routing_confirmed := coalesce(new.routing_confirmed, true);
    new.routing_note := coalesce(new.routing_note, 'Command selected by an authorised reviewer.');
    return new;
  end if;

  new.gps_candidate_command_id := null;
  new.gps_candidate_division_id := null;
  new.address_command_id := null;

  v_txt := ' ' || regexp_replace(
    lower(coalesce(new.lga, '') || ' ' || coalesce(new.location, '')),
    '[^a-z0-9]+', ' ', 'g'
  ) || ' ';

  select c.id,c.name into v_addr_id,v_addr_name
  from public.command c
  where position(
    ' ' || regexp_replace(lower(c.name),'[^a-z0-9]+',' ','g') || ' '
    in v_txt
  ) > 0
  order by length(c.name) desc
  limit 1;

  new.address_command_id := v_addr_id;

  -- GPS candidate is generated only from an active boundary polygon and a
  -- sufficiently accurate fix. Nearest-centroid matching is deliberately gone.
  if new.gps_captured and new.gps_accuracy_m is not null and new.gps_accuracy_m <= 250 then
    select cb.command_id,c.name,c.division_id,bd.version
      into v_gps_id,v_gps_name,v_gps_div,v_dataset_version
    from private.command_boundary cb
    join private.boundary_dataset bd on bd.id=cb.dataset_id and bd.status='active'
    join public.command c on c.id=cb.command_id
    where extensions.ST_Covers(
      cb.boundary,
      extensions.ST_SetSRID(extensions.ST_Point(new.longitude::float8,new.latitude::float8),4326)
    )
    order by
      case when c.type='Local Council Development Area' then 0 else 1 end,
      extensions.ST_Area(cb.boundary) asc
    limit 1;
  end if;

  new.gps_candidate_command_id := v_gps_id;
  new.gps_candidate_division_id := v_gps_div;

  if v_gps_id is not null then
    new.routing_method := 'gps_polygon_candidate';
    new.routing_confirmed := false;
    if v_addr_id is null then
      new.routing_note := 'GPS boundary candidate: ' || v_gps_name || ' Command (dataset ' || coalesce(v_dataset_version,'unknown') || '). State Overwatch confirmation required before dispatch.';
    elsif v_addr_id = v_gps_id then
      new.routing_note := 'GPS boundary candidate ' || v_gps_name || ' is corroborated by the written address. State Overwatch confirmation required before dispatch.';
    else
      new.routing_note := 'GPS suggests ' || v_gps_name || ' Command while the written address suggests ' || v_addr_name || ' Command. State Overwatch must resolve the conflict.';
    end if;
  elsif new.gps_captured then
    new.routing_method := case when new.gps_accuracy_m is null or new.gps_accuracy_m > 250 then 'gps_low_accuracy' else 'gps_pending_review' end;
    new.routing_confirmed := false;
    new.routing_note := 'GPS coordinates and accuracy preserved, but no active validated Command polygon matched. ' ||
      case when v_addr_id is not null then 'Written address suggests ' || v_addr_name || ' Command only; this is not a GPS assignment. ' else '' end ||
      'State Overwatch confirmation required before dispatch.';
  elsif v_addr_id is not null then
    new.routing_method := 'address_candidate';
    new.routing_confirmed := false;
    new.routing_note := 'Written address suggests ' || v_addr_name || ' Command only. No GPS fix; State Overwatch confirmation required before dispatch.';
  else
    new.routing_method := 'none';
    new.routing_confirmed := false;
    new.routing_note := 'Unrouted: no usable GPS boundary match or recognised address candidate. State Overwatch review required.';
  end if;

  return new;
exception when others then
  -- Never block an otherwise valid report because geographic matching failed.
  new.gps_candidate_command_id := null;
  new.gps_candidate_division_id := null;
  new.command_id := null;
  new.division_id := null;
  new.routing_method := 'none';
  new.routing_confirmed := false;
  new.routing_note := 'Geospatial matching failed safely; GPS and written address are retained for State Overwatch review.';
  return new;
end;
$function$;

revoke all on function private.route_incident() from public,anon,authenticated;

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

