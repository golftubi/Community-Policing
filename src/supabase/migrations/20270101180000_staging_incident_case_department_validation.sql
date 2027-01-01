-- Restrict incident and case department values to the approved five-department set.
ALTER TABLE public.incident
  ADD CONSTRAINT incident_department_allowed
  CHECK (department IS NULL OR department IN ('Admin','Intelligence','Operations','Provost','Parade'));
ALTER TABLE public.case
  ADD CONSTRAINT case_department_allowed
  CHECK (department IS NULL OR department IN ('Admin','Intelligence','Operations','Provost','Parade'));

-- Replace broad full-scope predicates with the shared department validator.
DROP POLICY IF EXISTS incident_insert_admin_or_same_department ON public.incident;
CREATE POLICY incident_insert_admin_or_same_department ON public.incident
FOR INSERT TO authenticated
WITH CHECK (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR (
      private.auth_access_scope() = 'full'
      AND private.can_access_scoped_department_resource(department,division_id,command_id)
    )
    OR (
      private.auth_access_scope() = 'department'
      AND private.can_access_scoped_department_resource(department,division_id,command_id)
    )
    OR (
      private.auth_access_scope() = 'officer'
      AND department = private.auth_department()
      AND created_by = (SELECT auth.uid())
      AND private.in_org_scope(division_id,command_id)
    )
  )
);

DROP POLICY IF EXISTS incident_read_admin_department_or_citizen_sourced ON public.incident;
CREATE POLICY incident_read_admin_department_or_citizen_sourced ON public.incident
FOR SELECT TO authenticated
USING (
  private.is_admin()
  OR (
    private.auth_access_scope() IN ('full','department')
    AND private.can_access_scoped_department_resource(department,division_id,command_id)
  )
  OR (
    private.auth_access_scope() = 'officer'
    AND department = private.auth_department()
    AND created_by = (SELECT auth.uid())
    AND private.in_org_scope(division_id,command_id)
  )
);

DROP POLICY IF EXISTS incident_update_admin_or_same_department ON public.incident;
CREATE POLICY incident_update_admin_or_same_department ON public.incident
FOR UPDATE TO authenticated
USING (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR (
      private.auth_access_scope() IN ('full','department')
      AND private.can_access_scoped_department_resource(department,division_id,command_id)
    )
    OR (
      private.auth_access_scope() = 'officer'
      AND department = private.auth_department()
      AND created_by = (SELECT auth.uid())
      AND private.in_org_scope(division_id,command_id)
    )
  )
)
WITH CHECK (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR (
      private.auth_access_scope() IN ('full','department')
      AND private.can_access_scoped_department_resource(department,division_id,command_id)
    )
    OR (
      private.auth_access_scope() = 'officer'
      AND department = private.auth_department()
      AND created_by = (SELECT auth.uid())
      AND private.in_org_scope(division_id,command_id)
    )
  )
);

DROP POLICY IF EXISTS case_insert_admin_or_same_department ON public.case;
CREATE POLICY case_insert_admin_or_same_department ON public.case
FOR INSERT TO authenticated
WITH CHECK (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR (
      private.auth_access_scope() IN ('full','department')
      AND private.can_access_scoped_department_resource(department,division_id,command_id)
    )
    OR (
      private.auth_access_scope() = 'officer'
      AND department = private.auth_department()
      AND created_by = (SELECT auth.uid())
      AND private.in_org_scope(division_id,command_id)
    )
  )
);

DROP POLICY IF EXISTS case_read_admin_or_same_department ON public.case;
CREATE POLICY case_read_admin_or_same_department ON public.case
FOR SELECT TO authenticated
USING (
  private.is_admin()
  OR (
    private.auth_access_scope() IN ('full','department')
    AND private.can_access_scoped_department_resource(department,division_id,command_id)
  )
  OR (
    private.auth_access_scope() = 'officer'
    AND department = private.auth_department()
    AND created_by = (SELECT auth.uid())
    AND private.in_org_scope(division_id,command_id)
  )
);

DROP POLICY IF EXISTS case_update_admin_or_same_department ON public.case;
CREATE POLICY case_update_admin_or_same_department ON public.case
FOR UPDATE TO authenticated
USING (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR (
      private.auth_access_scope() IN ('full','department')
      AND private.can_access_scoped_department_resource(department,division_id,command_id)
    )
    OR (
      private.auth_access_scope() = 'officer'
      AND department = private.auth_department()
      AND created_by = (SELECT auth.uid())
      AND private.in_org_scope(division_id,command_id)
    )
  )
)
WITH CHECK (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR (
      private.auth_access_scope() IN ('full','department')
      AND private.can_access_scoped_department_resource(department,division_id,command_id)
    )
    OR (
      private.auth_access_scope() = 'officer'
      AND department = private.auth_department()
      AND created_by = (SELECT auth.uid())
      AND private.in_org_scope(division_id,command_id)
    )
  )
);
