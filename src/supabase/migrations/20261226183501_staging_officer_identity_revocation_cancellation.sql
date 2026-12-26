-- Staging-only revocation cancellation with two-person control and immutable audit event.
alter table private.officer_identity_action_request
  add column if not exists cancelled_by uuid references auth.users(id) on delete restrict,
  add column if not exists cancelled_at timestamptz;

alter table private.officer_identity_action_request
  drop constraint if exists officer_identity_action_cancellation_check;
alter table private.officer_identity_action_request
  add constraint officer_identity_action_cancellation_check
  check ((status <> 'cancelled') or (cancelled_by is not null and cancelled_at is not null));

create or replace function public.cancel_officer_identity_revocation(
  p_action_request_id uuid,
  p_reason_code text,
  p_reason_note text default null
)
returns boolean
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_actor uuid := private.require_active_identity_provisioner();
  v_auth_user_id uuid;
  v_officer_id uuid;
  v_requester uuid;
  v_identity_status text;
  v_locked_action_id uuid;
begin
  if not private.valid_identity_reason_code(p_reason_code) then
    raise exception using errcode='22023',message='Invalid identity reason code';
  end if;
  if p_reason_note is not null and char_length(p_reason_note)>500 then
    raise exception using errcode='22023',message='Reason note exceeds 500 characters';
  end if;
  if p_reason_code='other_approved' and nullif(btrim(p_reason_note),'') is null then
    raise exception using errcode='22023',message='An explanatory note is required for other_approved';
  end if;

  select a.auth_user_id,a.officer_id,a.requested_by
    into v_auth_user_id,v_officer_id,v_requester
  from private.officer_identity_action_request a
  where a.id=p_action_request_id and a.action_type='revoke' and a.status='pending';

  if v_auth_user_id is null then
    raise exception using errcode='22023',message='No pending revocation request found';
  end if;

  select i.status into v_identity_status
  from private.officer_auth_identity i
  where i.auth_user_id=v_auth_user_id and i.officer_id=v_officer_id
    and i.status in ('pending','active','suspended')
  for update;

  if v_identity_status is null then
    raise exception using errcode='22023',message='Identity is no longer eligible for revocation';
  end if;

  select a.id into v_locked_action_id
  from private.officer_identity_action_request a
  where a.id=p_action_request_id and a.auth_user_id=v_auth_user_id
    and a.officer_id=v_officer_id and a.requested_by=v_requester
    and a.action_type='revoke' and a.status='pending'
  for update;

  if v_locked_action_id is null then
    raise exception using errcode='40001',message='Revocation request changed; retry the operation';
  end if;
  if v_requester=v_actor then
    raise exception using errcode='42501',message='A different provisioner must cancel the revocation request';
  end if;
  if not exists(
    select 1 from private.officer_identity_provisioner p
    join public.profiles pr on pr.id=p.auth_user_id
    where p.auth_user_id=v_requester and p.status='active' and pr.read_only=false
  ) then
    raise exception using errcode='42501',message='Original requestor is no longer an active provisioner';
  end if;

  update private.officer_identity_action_request
  set status='cancelled',cancelled_by=v_actor,cancelled_at=now()
  where id=p_action_request_id;

  insert into private.officer_identity_event(
    auth_user_id,officer_id,actor_user_id,event_type,previous_status,next_status,
    reason_code,reason_note,event_details
  )
  values(
    v_auth_user_id,v_officer_id,v_actor,'identity_revocation_cancelled',
    v_identity_status,v_identity_status,p_reason_code,nullif(btrim(p_reason_note),''),
    jsonb_build_object('action_request_id',p_action_request_id,'requested_by',v_requester)
  );
  return true;
end;
$function$;

revoke all on function public.cancel_officer_identity_revocation(uuid,text,text) from public, anon, service_role;
grant execute on function public.cancel_officer_identity_revocation(uuid,text,text) to authenticated;
