-- Staging-only bootstrap of the formally designated project/security owner.
-- Binds authority to a confirmed Supabase Auth UUID, never user-editable metadata.
create table private.project_security_owner (
  singleton boolean primary key default true check (singleton is true),
  auth_user_id uuid not null unique references auth.users(id) on delete restrict,
  status text not null default 'active' check (status in ('active','revoked')),
  authority_scope text not null check (authority_scope = 'staging_provisioner_governance'),
  authority_basis text not null,
  bound_at timestamptz not null default now(),
  revoked_at timestamptz,
  constraint project_security_owner_revocation_consistency
    check ((status = 'active' and revoked_at is null) or (status = 'revoked' and revoked_at is not null))
);

create table private.project_security_owner_event (
  id uuid primary key default gen_random_uuid(),
  owner_user_id uuid not null references auth.users(id) on delete restrict,
  actor_user_id uuid references auth.users(id) on delete restrict,
  event_type text not null check (event_type in ('owner_bound','owner_revoked')),
  event_details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

alter table private.project_security_owner enable row level security;
alter table private.project_security_owner force row level security;
alter table private.project_security_owner_event enable row level security;
alter table private.project_security_owner_event force row level security;

revoke all on table private.project_security_owner from public, anon, authenticated, service_role;
revoke all on table private.project_security_owner_event from public, anon, authenticated, service_role;

create function private.reject_owner_audit_mutation()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'project security owner audit is append-only';
end;
$$;

create trigger project_security_owner_event_no_update_delete
before update or delete on private.project_security_owner_event
for each row execute function private.reject_owner_audit_mutation();

create trigger project_security_owner_event_no_truncate
before truncate on private.project_security_owner_event
for each statement execute function private.reject_owner_audit_mutation();

revoke all on function private.reject_owner_audit_mutation() from public, anon, authenticated, service_role;

create function private.is_project_security_owner()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from private.project_security_owner as owner_binding
    where owner_binding.singleton is true
      and owner_binding.auth_user_id = (select auth.uid())
      and owner_binding.status = 'active'
      and owner_binding.authority_scope = 'staging_provisioner_governance'
  );
$$;

revoke all on function private.is_project_security_owner() from public, anon, authenticated, service_role;
grant usage on schema private to authenticated;
grant execute on function private.is_project_security_owner() to authenticated;

do $$
declare
  v_owner_id uuid := '8c5d6d8e-7dce-402c-ae28-9692f1fb7a71';
begin
  if not exists (
    select 1 from auth.users
    where id = v_owner_id
      and lower(email) = lower('golf90002000@gmail.com')
      and email_confirmed_at is not null
  ) then
    raise exception 'Expected confirmed staging owner Auth identity was not found; aborting bootstrap';
  end if;

  if exists (select 1 from private.project_security_owner) then
    raise exception 'Owner registry is not empty; refusing to replace an existing binding';
  end if;

  insert into private.project_security_owner
    (singleton, auth_user_id, authority_scope, authority_basis)
  values
    (true, v_owner_id, 'staging_provisioner_governance',
     'Formally designated Community Policing project/security owner; staging-only authority confirmed 2026-12-26');

  insert into private.project_security_owner_event
    (owner_user_id, actor_user_id, event_type, event_details)
  values
    (v_owner_id, null, 'owner_bound',
     jsonb_build_object(
       'bootstrap_method', 'reviewed_staging_migration',
       'authority_scope', 'staging_provisioner_governance',
       'designation_date', '2026-12-26',
       'production_authority', false
     ));
end;
$$;

comment on table private.project_security_owner is
  'Single staging-only project/security owner binding; Auth UUID based and inaccessible to client roles.';
comment on table private.project_security_owner_event is
  'Append-only audit history for staging project/security owner authority.';
comment on function private.is_project_security_owner() is
  'Returns true only for the active Auth UUID bound as staging project/security owner.';
