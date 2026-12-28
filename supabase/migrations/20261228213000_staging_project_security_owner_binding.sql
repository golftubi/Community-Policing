-- Staging-only project/security owner registry and Auth UUID check.
-- Owner binding is performed separately through a restricted staging bootstrap operation.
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
returns trigger language plpgsql set search_path = ''
as $$ begin raise exception 'project security owner audit is append-only'; end; $$;
create trigger project_security_owner_event_no_update_delete
before update or delete on private.project_security_owner_event
for each row execute function private.reject_owner_audit_mutation();
revoke all on function private.reject_owner_audit_mutation() from public, anon, authenticated, service_role;
create function private.is_project_security_owner()
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from private.project_security_owner as owner_binding
    where owner_binding.singleton is true
      and owner_binding.auth_user_id = (select auth.uid())
      and owner_binding.status = 'active'
      and owner_binding.authority_scope = 'staging_provisioner_governance'
  );
$$;
revoke all on function private.is_project_security_owner() from public, anon, authenticated, service_role;
grant usage on schema private to authenticated;
grant execute on function private.is_project_security_owner() to authenticated;
comment on table private.project_security_owner is 'Single staging-only project/security owner binding; Auth UUID based and inaccessible to client roles.';
comment on table private.project_security_owner_event is 'Append-only audit history for staging project/security owner authority.';
comment on function private.is_project_security_owner() is 'Returns true only for the active Auth UUID bound as staging project/security owner.';