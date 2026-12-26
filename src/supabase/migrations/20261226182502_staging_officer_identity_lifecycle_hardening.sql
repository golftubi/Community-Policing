-- STAGING ONLY. Applied to community-policing-staging (lyehnkjstbdvpkikvgfm).
-- Officer identity lifecycle hardening: 72h expiry, requestor revalidation,
-- cancellation, immediate suspension, and dual-control permanent revocation.

alter table private.officer_auth_identity
  add column if not exists expires_at timestamptz,
  add column if not exists cancelled_at timestamptz,
  add column if not exists reason_note text;

alter table private.officer_auth_identity drop constraint if exists officer_auth_identity_status_check;
alter table private.officer_auth_identity add constraint officer_auth_identity_status_check
  check (status in ('pending','active','suspended','revoked','expired','cancelled'));
alter table private.officer_auth_identity add constraint officer_auth_identity_reason_note_length
  check (reason_note is null or char_length(reason_note)<=500);

alter table private.officer_identity_event add column if not exists reason_note text;
alter table private.officer_identity_event drop constraint if exists officer_identity_event_event_type_check;
alter table private.officer_identity_event add constraint officer_identity_event_event_type_check
  check (event_type in ('link_requested','link_activated','identity_suspended','identity_revoked',
    'identity_request_cancelled','identity_request_expired','identity_revocation_requested','identity_revocation_approved'));
alter table private.officer_identity_event drop constraint if exists officer_identity_event_next_status_check;
alter table private.officer_identity_event add constraint officer_identity_event_next_status_check
  check (next_status in ('pending','active','suspended','revoked','expired','cancelled'));
alter table private.officer_identity_event add constraint officer_identity_event_reason_note_length
  check (reason_note is null or char_length(reason_note)<=500);

create table if not exists private.officer_identity_action_request (
  id uuid primary key default gen_random_uuid(),
  auth_user_id uuid not null references auth.users(id) on delete restrict,
  officer_id uuid not null references public.officer(id) on delete restrict,
  action_type text not null check (action_type='revoke'),
  status text not null default 'pending' check (status in ('pending','approved','cancelled')),
  requested_by uuid not null references auth.users(id) on delete restrict,
  approved_by uuid references auth.users(id) on delete restrict,
  reason_code text not null,
  reason_note text,
  requested_at timestamptz not null default now(),
  approved_at timestamptz,
  constraint officer_identity_action_note_length check (reason_note is null or char_length(reason_note)<=500),
  constraint officer_identity_action_approval_check
    check (status<>'approved' or (approved_by is not null and approved_at is not null))
);
create unique index if not exists officer_identity_one_pending_revoke_idx
  on private.officer_identity_action_request(auth_user_id,action_type) where status='pending';
create index if not exists officer_identity_action_request_created_idx
  on private.officer_identity_action_request(status,requested_at desc);
alter table private.officer_identity_action_request enable row level security;
revoke all on private.officer_identity_action_request from public,anon,authenticated,service_role;

create or replace function private.valid_identity_reason_code(p_code text)
returns boolean language sql immutable set search_path='' as $$
 select coalesce(p_code=any(array['new_officer_account','identity_correction','account_replacement',
 'security_review','personnel_status_change','administrative_error','other_approved']::text[]),false);
$$;
revoke all on function private.valid_identity_reason_code(text) from public,anon,authenticated,service_role;

create or replace function public.request_officer_identity_link(
 p_auth_user_id uuid,p_officer_id uuid,p_reason_code text,p_reason_note text default null
) returns uuid language plpgsql security definer set search_path='' as $$
declare v_actor uuid:=private.require_active_identity_provisioner(); v_id uuid; v_now timestamptz:=now();
begin
 if p_auth_user_id is null or p_officer_id is null then raise exception using errcode='22023',message='Auth user and officer identifiers are required'; end if;
 if not private.valid_identity_reason_code(p_reason_code) then raise exception using errcode='22023',message='Invalid identity reason code'; end if;
 if p_reason_note is not null and char_length(p_reason_note)>500 then raise exception using errcode='22023',message='Reason note exceeds 500 characters'; end if;
 if p_reason_code='other_approved' and nullif(btrim(p_reason_note),'') is null then raise exception using errcode='22023',message='An explanatory note is required for other_approved'; end if;
 if not exists(select 1 from auth.users where id=p_auth_user_id) or not exists(select 1 from public.profiles where id=p_auth_user_id) then raise exception using errcode='22023',message='Target Auth user and profile must exist'; end if;
 if not exists(select 1 from public.profiles where id=p_auth_user_id and read_only=false) then raise exception using errcode='42501',message='Target profile is read-only'; end if;
 if not exists(select 1 from public.officer where id=p_officer_id and lower(btrim(coalesce(status,'')))='active') then raise exception using errcode='22023',message='Target personnel record is not active'; end if;
 if exists(select 1 from private.officer_auth_identity where auth_user_id=p_auth_user_id or officer_id=p_officer_id) then raise exception using errcode='23505',message='Auth user or officer already has an identity record'; end if;
 insert into private.officer_auth_identity(auth_user_id,officer_id,status,reason_code,reason_note,expires_at)
 values(p_auth_user_id,p_officer_id,'pending',p_reason_code,nullif(btrim(p_reason_note),''),v_now+interval '72 hours')
 returning auth_user_id into v_id;
 insert into private.officer_identity_event(auth_user_id,officer_id,actor_user_id,event_type,previous_status,next_status,reason_code,reason_note)
 values(p_auth_user_id,p_officer_id,v_actor,'link_requested',null,'pending',p_reason_code,nullif(btrim(p_reason_note),''));
 return v_id;
end; $$;

create or replace function public.activate_officer_identity_link(
 p_auth_user_id uuid,p_reason_code text,p_reason_note text default null
) returns boolean language plpgsql security definer set search_path='' as $$
declare v_actor uuid:=private.require_active_identity_provisioner(); v_officer_id uuid; v_requester uuid; v_expires_at timestamptz; v_now timestamptz:=now();
begin
 if not private.valid_identity_reason_code(p_reason_code) then raise exception using errcode='22023',message='Invalid identity reason code'; end if;
 if p_reason_note is not null and char_length(p_reason_note)>500 then raise exception using errcode='22023',message='Reason note exceeds 500 characters'; end if;
 if p_reason_code='other_approved' and nullif(btrim(p_reason_note),'') is null then raise exception using errcode='22023',message='An explanatory note is required for other_approved'; end if;
 select officer_id,expires_at into v_officer_id,v_expires_at from private.officer_auth_identity where auth_user_id=p_auth_user_id and status='pending' for update;
 if v_officer_id is null then raise exception using errcode='22023',message='No pending identity link was found'; end if;
 if v_expires_at is null or v_expires_at<=v_now then
   update private.officer_auth_identity set status='expired',updated_at=v_now where auth_user_id=p_auth_user_id;
   insert into private.officer_identity_event(auth_user_id,officer_id,actor_user_id,event_type,previous_status,next_status,reason_code)
   values(p_auth_user_id,v_officer_id,v_actor,'identity_request_expired','pending','expired','personnel_status_change');
   return false;
 end if;
 select actor_user_id into v_requester from private.officer_identity_event
 where auth_user_id=p_auth_user_id and event_type='link_requested' order by created_at desc limit 1;
 if v_requester is null or v_requester=v_actor then raise exception using errcode='42501',message='A different appointed provisioner must approve the request'; end if;
 if not exists(select 1 from private.officer_identity_provisioner p join public.profiles pr on pr.id=p.auth_user_id
   where p.auth_user_id=v_requester and p.status='active' and pr.read_only=false) then
   raise exception using errcode='42501',message='Original requestor is no longer an active provisioner';
 end if;
 if not exists(select 1 from public.officer where id=v_officer_id and lower(btrim(coalesce(status,'')))='active')
    or not exists(select 1 from public.profiles where id=p_auth_user_id and read_only=false) then
   raise exception using errcode='42501',message='Officer or target profile is no longer eligible';
 end if;
 update private.officer_auth_identity set status='active',linked_at=v_now,linked_by=v_actor,updated_at=v_now,
   reason_code=p_reason_code,reason_note=nullif(btrim(p_reason_note),'') where auth_user_id=p_auth_user_id;
 insert into private.officer_identity_event(auth_user_id,officer_id,actor_user_id,event_type,previous_status,next_status,reason_code,reason_note)
 values(p_auth_user_id,v_officer_id,v_actor,'link_activated','pending','active',p_reason_code,nullif(btrim(p_reason_note),''));
 return true;
end; $$;

create or replace function public.cancel_officer_identity_link(
 p_auth_user_id uuid,p_reason_code text,p_reason_note text default null
) returns boolean language plpgsql security definer set search_path='' as $$
declare v_actor uuid:=private.require_active_identity_provisioner(); v_officer_id uuid; v_requester uuid;
begin
 if not private.valid_identity_reason_code(p_reason_code) then raise exception using errcode='22023',message='Invalid identity reason code'; end if;
 if p_reason_note is not null and char_length(p_reason_note)>500 then raise exception using errcode='22023',message='Reason note exceeds 500 characters'; end if;
 select officer_id into v_officer_id from private.officer_auth_identity where auth_user_id=p_auth_user_id and status='pending' for update;
 if v_officer_id is null then raise exception using errcode='22023',message='No pending link found'; end if;
 select actor_user_id into v_requester from private.officer_identity_event where auth_user_id=p_auth_user_id and event_type='link_requested' order by created_at desc limit 1;
 if v_requester is null or v_requester=v_actor then raise exception using errcode='42501',message='A different provisioner must cancel the request'; end if;
 update private.officer_auth_identity set status='cancelled',cancelled_at=now(),updated_at=now(),reason_code=p_reason_code,
   reason_note=nullif(btrim(p_reason_note),'') where auth_user_id=p_auth_user_id;
 insert into private.officer_identity_event(auth_user_id,officer_id,actor_user_id,event_type,previous_status,next_status,reason_code,reason_note)
 values(p_auth_user_id,v_officer_id,v_actor,'identity_request_cancelled','pending','cancelled',p_reason_code,nullif(btrim(p_reason_note),''));
 return true;
end; $$;

create or replace function public.change_officer_identity_status(
 p_auth_user_id uuid,p_new_status text,p_reason_code text,p_reason_note text default null
) returns boolean language plpgsql security definer set search_path='' as $$
declare v_actor uuid:=private.require_active_identity_provisioner(); v_officer_id uuid; v_previous text;
begin
 if p_new_status<>'suspended' then raise exception using errcode='22023',message='This action supports emergency suspension only; permanent revocation requires dual approval'; end if;
 if not private.valid_identity_reason_code(p_reason_code) then raise exception using errcode='22023',message='Invalid identity reason code'; end if;
 if p_reason_note is not null and char_length(p_reason_note)>500 then raise exception using errcode='22023',message='Reason note exceeds 500 characters'; end if;
 select officer_id,status into v_officer_id,v_previous from private.officer_auth_identity
 where auth_user_id=p_auth_user_id and status in ('pending','active') for update;
 if v_officer_id is null then raise exception using errcode='22023',message='No suspendable identity link found'; end if;
 update private.officer_auth_identity set status='suspended',suspended_at=now(),updated_at=now(),reason_code=p_reason_code,
   reason_note=nullif(btrim(p_reason_note),'') where auth_user_id=p_auth_user_id;
 insert into private.officer_identity_event(auth_user_id,officer_id,actor_user_id,event_type,previous_status,next_status,reason_code,reason_note)
 values(p_auth_user_id,v_officer_id,v_actor,'identity_suspended',v_previous,'suspended',p_reason_code,nullif(btrim(p_reason_note),''));
 return true;
end; $$;

create or replace function public.request_officer_identity_revocation(
 p_auth_user_id uuid,p_reason_code text,p_reason_note text default null
) returns uuid language plpgsql security definer set search_path='' as $$
declare v_actor uuid:=private.require_active_identity_provisioner(); v_officer_id uuid; v_id uuid;
begin
 if not private.valid_identity_reason_code(p_reason_code) then raise exception using errcode='22023',message='Invalid identity reason code'; end if;
 if p_reason_note is not null and char_length(p_reason_note)>500 then raise exception using errcode='22023',message='Reason note exceeds 500 characters'; end if;
 if p_reason_code='other_approved' and nullif(btrim(p_reason_note),'') is null then raise exception using errcode='22023',message='An explanatory note is required for other_approved'; end if;
 select officer_id into v_officer_id from private.officer_auth_identity where auth_user_id=p_auth_user_id and status in ('pending','active','suspended') for update;
 if v_officer_id is null then raise exception using errcode='22023',message='No revocable identity link found'; end if;
 insert into private.officer_identity_action_request(auth_user_id,officer_id,action_type,requested_by,reason_code,reason_note)
 values(p_auth_user_id,v_officer_id,'revoke',v_actor,p_reason_code,nullif(btrim(p_reason_note),'')) returning id into v_id;
 insert into private.officer_identity_event(auth_user_id,officer_id,actor_user_id,event_type,previous_status,next_status,reason_code,reason_note,event_details)
 values(p_auth_user_id,v_officer_id,v_actor,'identity_revocation_requested',null,'revoked',p_reason_code,nullif(btrim(p_reason_note),''),jsonb_build_object('action_request_id',v_id));
 return v_id;
end; $$;

create or replace function public.approve_officer_identity_revocation(
 p_action_request_id uuid,p_reason_code text,p_reason_note text default null
) returns boolean language plpgsql security definer set search_path='' as $$
declare v_actor uuid:=private.require_active_identity_provisioner(); v_auth_user_id uuid; v_officer_id uuid; v_requester uuid; v_identity_status text;
begin
 if not private.valid_identity_reason_code(p_reason_code) then raise exception using errcode='22023',message='Invalid identity reason code'; end if;
 if p_reason_note is not null and char_length(p_reason_note)>500 then raise exception using errcode='22023',message='Reason note exceeds 500 characters'; end if;
 select auth_user_id,officer_id,requested_by into v_auth_user_id,v_officer_id,v_requester
 from private.officer_identity_action_request where id=p_action_request_id and action_type='revoke' and status='pending' for update;
 if v_auth_user_id is null then raise exception using errcode='22023',message='No pending revocation request found'; end if;
 if v_requester=v_actor then raise exception using errcode='42501',message='A different provisioner must approve permanent revocation'; end if;
 if not exists(select 1 from private.officer_identity_provisioner p join public.profiles pr on pr.id=p.auth_user_id
   where p.auth_user_id=v_requester and p.status='active' and pr.read_only=false) then
   raise exception using errcode='42501',message='Original revocation requestor is no longer active';
 end if;
 select status into v_identity_status from private.officer_auth_identity where auth_user_id=v_auth_user_id and officer_id=v_officer_id
   and status in ('pending','active','suspended') for update;
 if v_identity_status is null then raise exception using errcode='22023',message='Identity is no longer eligible for revocation'; end if;
 update private.officer_auth_identity set status='revoked',revoked_at=now(),updated_at=now(),reason_code=p_reason_code,
   reason_note=nullif(btrim(p_reason_note),'') where auth_user_id=v_auth_user_id;
 update private.officer_identity_action_request set status='approved',approved_by=v_actor,approved_at=now() where id=p_action_request_id;
 insert into private.officer_identity_event(auth_user_id,officer_id,actor_user_id,event_type,previous_status,next_status,reason_code,reason_note,event_details)
 values(v_auth_user_id,v_officer_id,v_actor,'identity_revocation_approved',v_identity_status,'revoked',p_reason_code,
   nullif(btrim(p_reason_note),''),jsonb_build_object('action_request_id',p_action_request_id,'requested_by',v_requester));
 return true;
end; $$;

revoke all on function public.request_officer_identity_link(uuid,uuid,text) from public,anon,authenticated,service_role;
revoke all on function public.activate_officer_identity_link(uuid,text) from public,anon,authenticated,service_role;
revoke all on function public.change_officer_identity_status(uuid,text,text) from public,anon,authenticated,service_role;
revoke all on function public.request_officer_identity_link(uuid,uuid,text,text) from public,anon,service_role;
revoke all on function public.activate_officer_identity_link(uuid,text,text) from public,anon,service_role;
revoke all on function public.cancel_officer_identity_link(uuid,text,text) from public,anon,service_role;
revoke all on function public.change_officer_identity_status(uuid,text,text,text) from public,anon,service_role;
revoke all on function public.request_officer_identity_revocation(uuid,text,text) from public,anon,service_role;
revoke all on function public.approve_officer_identity_revocation(uuid,text,text) from public,anon,service_role;
grant execute on function public.request_officer_identity_link(uuid,uuid,text,text) to authenticated;
grant execute on function public.activate_officer_identity_link(uuid,text,text) to authenticated;
grant execute on function public.cancel_officer_identity_link(uuid,text,text) to authenticated;
grant execute on function public.change_officer_identity_status(uuid,text,text,text) to authenticated;
grant execute on function public.request_officer_identity_revocation(uuid,text,text) to authenticated;
grant execute on function public.approve_officer_identity_revocation(uuid,text,text) to authenticated;
