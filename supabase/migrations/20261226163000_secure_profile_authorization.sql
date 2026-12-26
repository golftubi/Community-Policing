-- Harden profile authorization in isolated staging.
-- A user's own profile row is never self-updatable through the Data API.
-- Only a non-read-only administrator may update profile rows.
create or replace function private.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = (select auth.uid())
      and p.role = 'admin'
      and p.read_only = false
  );
$$;

revoke all on function private.is_admin() from public, anon, authenticated;
grant usage on schema private to authenticated;
grant execute on function private.is_admin() to authenticated;

alter table public.profiles enable row level security;
drop policy if exists profiles_select_self_or_admin on public.profiles;
drop policy if exists profiles_update_admin_only on public.profiles;

create policy profiles_select_self_or_admin
on public.profiles
for select
to authenticated
using ((select auth.uid()) = id or (select private.is_admin()));

create policy profiles_update_admin_only
on public.profiles
for update
to authenticated
using ((select private.is_admin()))
with check ((select private.is_admin()));

revoke all on table public.profiles from anon, authenticated;
grant select, update on table public.profiles to authenticated;
