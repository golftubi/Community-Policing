-- Staging only: controlled, two-person officer identity provisioning.
-- No provisioners are appointed by this migration. Provisioner allowlist is intentionally empty.

create table if not exists private.officer_identity_provisioner (
  auth_user_id uuid primary key references auth.users(id) on delete restrict,
  status text not null default 'pending' check (status in ('pending','active','revoked')),
  appointed_by uuid references auth.users(id) on delete restrict,
  appointed_at timestamptz,
  revoked_by uuid references auth.users(id) on delete restrict,
  revoked_at timestamptz,
  reason_code text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint officer_identity_provisioner_active_check
    check (status <> 'active' or (appointed_by is not null and appointed_at is not null)),
  constraint officer_identity_provisioner_revoked_check
    check (status <> 'revoked' or (revoked_by is not null and revoked_at is not null))
);

create table if not exists private.officer_identity_event (
  id uuid primary key default gen_random_uuid(),
  auth_user_id uuid not null references auth.users(id) on delete restrict,
  officer_id uuid not null references public.officer(id) on delete restrict,
  actor_user_id uuid references auth.users(id) on delete restrict,
  event_type text not null check (event_type in ('link_requested','link_activated','identity_suspended','identity_revoked')),
  previous_status text,
  next_status text not null check (next_status in ('pending','active','suspended','revoked')),
  reason_code text,
  event_details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists officer_identity_event_target_created_idx
  on private.officer_identity_event(auth_user_id, created_at desc);
create index if not exists officer_identity_event_officer_created_idx
  on private.officer_identity_event(officer_id, created_at desc);

alter table private.officer_identity_provisioner enable row level security;
alter table private.officer_identity_event enable row level security;
revoke all on private.officer_identity_provisioner from public, anon, authenticated, service_role;
revoke all on private.officer_identity_event from public, anon, authenticated, service_role;

create or replace function private.prevent_officer_identity_event_mutation()
returns trigger language plpgsql set search_path = '' as $$
begin
  raise exception using errcode = '55000', message = 'Officer identity audit events are append-only';
end;
$$;
drop trigger if exists officer_identity_event_no_mutation on private.officer_identity_event;
create trigger officer_identity_event_no_mutation
before update or delete on private.officer_identity_event
for each row execute function private.prevent_officer_identity_event_mutation();

create or replace function private.require_active_identity_provisioner()
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_actor uuid := auth.uid();
begin
  if v_actor is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;
  if not exists (
    select 1 from private.officer_identity_provisioner p
    join public.profiles pr on pr.id=p.auth_user_id
    where p.auth_user_id=v_actor and p.status='active' and pr.read_only=false
  ) then
    raise exception using errcode = '42501', message = 'An appointed active identity provisioner is required';
  end if;
  return v_actor;
end;
$$;
revoke all on function private.require_active_identity_provisioner() from public, anon, authenticated, service_role;

create or replace function public.request_officer_identity_link(p_auth_user_id uuid,p_officer_id uuid,p_reason_code text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_actor uuid := private.require_active_identity_provisioner(); v_id uuid;
begin
  if p_auth_user_id is null or p_officer_id is null then
    raise exception using errcode = '22023', message = 'Auth user and officer identifiers are required';
  end if;
  if nullif(btrim(p_reason_code),'') is null then
    raise exception using errcode = '22023', message = 'A reason code is required';
  end if;
  if not exists (select 1 from auth.users u where u.id=p_auth_user_id) then
    raise exception using errcode = '22023', message = 'Target Auth user does not exist';
  end if;
  if not exists (select 1 from public.profiles pr where pr.id=p_auth_user_id) then
    raise exception using errcode = '22023', message = 'Target user profile is not ready';
  end if;
  if not exists (select 1 from public.officer o where o.id=p_officer_id and lower(btrim(coalesce(o.status,'')))='active') then
    raise exception using errcode = '22023', message = 'Target personnel record is not active';
  end if;
  if exists (select 1 from private.officer_auth_identity i where i.auth_user_id=p_auth_user_id or i.officer_id=p_officer_id) then
    raise exception using errcode = '23505', message = 'Auth user or officer is already linked; review existing identity instead';
  end if;
  insert into private.officer_auth_identity(auth_user_id,officer_id,status,reason_code)
  values(p_auth_user_id,p_officer_id,'pending',btrim(p_reason_code))
  returning auth_user_id into v_id;
  insert into private.officer_identity_event(auth_user_id,officer_id,actor_user_id,event_type,previous_status,next_status,reason_code)
  values(p_auth_user_id,p_officer_id,v_actor,'link_requested',null,'pending',btrim(p_reason_code));
  return v_id;
end;
$$;

create or replace function public.activate_officer_identity_link(p_auth_user_id uuid,p_reason_code text)
returns boolean language plpgsql security definer set search_path = '' as $$
declare v_actor uuid := private.require_active_identity_provisioner(); v_officer_id uuid; v_requester uuid;
begin
  if nullif(btrim(p_reason_code),'') is null then
    raise exception using errcode = '22023', message = 'A reason code is required';
  end if;
  select i.officer_id into v_officer_id
  from private.officer_auth_identity i
  join public.officer o on o.id=i.officer_id
  join public.profiles pr on pr.id=i.auth_user_id
  where i.auth_user_id=p_auth_user_id and i.status='pending'
    and lower(btrim(coalesce(o.status,'')))='active' and pr.read_only=false
  for update;
  if v_officer_id is null then
    raise exception using errcode = '22023', message = 'No eligible pending identity link was found';
  end if;
  select e.actor_user_id into v_requester
  from private.officer_identity_event e
  where e.auth_user_id=p_auth_user_id and e.event_type='link_requested'
  order by e.created_at desc limit 1;
  if v_requester is null or v_requester=v_actor then
    raise exception using errcode = '42501', message = 'A different appointed provisioner must approve the link request';
  end if;
  update private.officer_auth_identity
  set status='active',linked_at=now(),linked_by=v_actor,updated_at=now()
  where auth_user_id=p_auth_user_id;
  insert into private.officer_identity_event(auth_user_id,officer_id,actor_user_id,event_type,previous_status,next_status,reason_code)
  values(p_auth_user_id,v_officer_id,v_actor,'link_activated','pending','active',btrim(p_reason_code));
  return true;
end;
$$;

create or replace function public.change_officer_identity_status(p_auth_user_id uuid,p_new_status text,p_reason_code text)
returns boolean language plpgsql security definer set search_path = '' as $$
declare v_actor uuid := private.require_active_identity_provisioner(); v_officer_id uuid; v_previous text; v_event text;
begin
  if p_new_status not in ('suspended','revoked') then
    raise exception using errcode = '22023', message = 'Only suspended or revoked status is supported here';
  end if;
  if nullif(btrim(p_reason_code),'') is null then
    raise exception using errcode = '22023', message = 'A reason code is required';
  end if;
  select i.officer_id,i.status into v_officer_id,v_previous
  from private.officer_auth_identity i
  where i.auth_user_id=p_auth_user_id and i.status in ('pending','active','suspended')
  for update;
  if v_officer_id is null then
    raise exception using errcode = '22023', message = 'No changeable identity link was found';
  end if;
  update private.officer_auth_identity
  set status=p_new_status,
      suspended_at=case when p_new_status='suspended' then now() else suspended_at end,
      revoked_at=case when p_new_status='revoked' then now() else revoked_at end,
      reason_code=btrim(p_reason_code),updated_at=now()
  where auth_user_id=p_auth_user_id;
  v_event := case when p_new_status='suspended' then 'identity_suspended' else 'identity_revoked' end;
  insert into private.officer_identity_event(auth_user_id,officer_id,actor_user_id,event_type,previous_status,next_status,reason_code)
  values(p_auth_user_id,v_officer_id,v_actor,v_event,v_previous,p_new_status,btrim(p_reason_code));
  return true;
end;
$$;

revoke all on function public.request_officer_identity_link(uuid,uuid,text) from public,anon,service_role;
revoke all on function public.activate_officer_identity_link(uuid,text) from public,anon,service_role;
revoke all on function public.change_officer_identity_status(uuid,text,text) from public,anon,service_role;
grant execute on function public.request_officer_identity_link(uuid,uuid,text) to authenticated;
grant execute on function public.activate_officer_identity_link(uuid,text) to authenticated;
grant execute on function public.change_officer_identity_status(uuid,text,text) to authenticated;

comment on table private.officer_identity_provisioner is 'Staging identity provisioner allowlist. No active provisioners are appointed by this migration.';
comment on table private.officer_identity_event is 'Append-only audit trail for officer identity linking and status changes.';
