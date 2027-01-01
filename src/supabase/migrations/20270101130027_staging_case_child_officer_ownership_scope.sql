-- Permit field officers to work only with timeline/evidence records
-- attached to cases they personally created, in their own department and Command scope.
-- Full and department Overwatch access remains inherited from the parent case.
-- Deletes remain administrator-only.

drop policy if exists case_note_insert_case_scope on public.case_note;
create policy case_note_insert_case_scope
on public.case_note for insert to authenticated
with check (
  not private.auth_read_only()
  and exists (
    select 1 from public."case" c
    where c.id = case_note.case_id
      and (
        private.is_admin()
        or private.can_access_scoped_department_resource(c.department,c.division_id,c.command_id)
        or (
          private.auth_access_scope() = 'officer'
          and c.department = private.auth_department()
          and c.created_by = (select auth.uid())
          and private.in_org_scope(c.division_id,c.command_id)
        )
      )
  )
);

drop policy if exists case_note_read_case_scope on public.case_note;
create policy case_note_read_case_scope
on public.case_note for select to authenticated
using (
  exists (
    select 1 from public."case" c
    where c.id = case_note.case_id
      and (
        private.is_admin()
        or private.can_access_scoped_department_resource(c.department,c.division_id,c.command_id)
        or (
          private.auth_access_scope() = 'officer'
          and c.department = private.auth_department()
          and c.created_by = (select auth.uid())
          and private.in_org_scope(c.division_id,c.command_id)
        )
      )
  )
);

drop policy if exists case_note_update_case_scope on public.case_note;
create policy case_note_update_case_scope
on public.case_note for update to authenticated
using (
  not private.auth_read_only()
  and exists (
    select 1 from public."case" c
    where c.id = case_note.case_id
      and (
        private.is_admin()
        or private.can_access_scoped_department_resource(c.department,c.division_id,c.command_id)
        or (
          private.auth_access_scope() = 'officer'
          and c.department = private.auth_department()
          and c.created_by = (select auth.uid())
          and private.in_org_scope(c.division_id,c.command_id)
        )
      )
  )
)
with check (
  not private.auth_read_only()
  and exists (
    select 1 from public."case" c
    where c.id = case_note.case_id
      and (
        private.is_admin()
        or private.can_access_scoped_department_resource(c.department,c.division_id,c.command_id)
        or (
          private.auth_access_scope() = 'officer'
          and c.department = private.auth_department()
          and c.created_by = (select auth.uid())
          and private.in_org_scope(c.division_id,c.command_id)
        )
      )
  )
);

drop policy if exists evidence_insert_case_scope on public.evidence;
create policy evidence_insert_case_scope
on public.evidence for insert to authenticated
with check (
  not private.auth_read_only()
  and exists (
    select 1 from public."case" c
    where c.id = evidence.case_id
      and (
        private.is_admin()
        or private.can_access_scoped_department_resource(c.department,c.division_id,c.command_id)
        or (
          private.auth_access_scope() = 'officer'
          and c.department = private.auth_department()
          and c.created_by = (select auth.uid())
          and private.in_org_scope(c.division_id,c.command_id)
        )
      )
  )
);

drop policy if exists evidence_read_case_scope on public.evidence;
create policy evidence_read_case_scope
on public.evidence for select to authenticated
using (
  exists (
    select 1 from public."case" c
    where c.id = evidence.case_id
      and (
        private.is_admin()
        or private.can_access_scoped_department_resource(c.department,c.division_id,c.command_id)
        or (
          private.auth_access_scope() = 'officer'
          and c.department = private.auth_department()
          and c.created_by = (select auth.uid())
          and private.in_org_scope(c.division_id,c.command_id)
        )
      )
  )
);

drop policy if exists evidence_update_case_scope on public.evidence;
create policy evidence_update_case_scope
on public.evidence for update to authenticated
using (
  not private.auth_read_only()
  and exists (
    select 1 from public."case" c
    where c.id = evidence.case_id
      and (
        private.is_admin()
        or private.can_access_scoped_department_resource(c.department,c.division_id,c.command_id)
        or (
          private.auth_access_scope() = 'officer'
          and c.department = private.auth_department()
          and c.created_by = (select auth.uid())
          and private.in_org_scope(c.division_id,c.command_id)
        )
      )
  )
)
with check (
  not private.auth_read_only()
  and exists (
    select 1 from public."case" c
    where c.id = evidence.case_id
      and (
        private.is_admin()
        or private.can_access_scoped_department_resource(c.department,c.division_id,c.command_id)
        or (
          private.auth_access_scope() = 'officer'
          and c.department = private.auth_department()
          and c.created_by = (select auth.uid())
          and private.in_org_scope(c.division_id,c.command_id)
        )
      )
  )
);
