-- Staging-only hardening: keep the unscoped legacy link table admin-only
-- and ensure read-only administrator profiles cannot mutate it.
drop policy if exists link_admin_only_all on public.link;

create policy link_admin_only_all
on public.link
for all
to authenticated
using (not private.auth_read_only() and private.is_admin())
with check (not private.auth_read_only() and private.is_admin());
