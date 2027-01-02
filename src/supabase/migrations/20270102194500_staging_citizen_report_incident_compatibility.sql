-- Align citizen report promotion with the current incident source and department constraints.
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
    routing_note,address_command_id
  ) values (
    'Citizen report — ' || v_intake.incident_type,
    v_intake.incident_type,p_priority,v_intake.description,v_intake.written_address,
    v_intake.latitude,v_intake.longitude,v_intake.lga_text,'Lagos',
    v_intake.created_at,'Reported',p_department,'Citizen',v_intake.anonymous,
    v_command.division_id,v_command.id,v_actor,
    (v_intake.latitude is not null),v_intake.gps_accuracy_m,
    case when v_intake.latitude is not null then 'gps_reviewed' else 'manual_review' end,
    true,
    coalesce(nullif(btrim(p_review_note),''),'State Overwatch confirmed ' || v_command.name || ' Command from the citizen report location.'),
    v_intake.candidate_command_id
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


