-- Enforce the approved geographic scope for all incident and case writes.
-- Command Overwatch includes its own LGA Command and its direct LCDA child Commands.
CREATE OR REPLACE FUNCTION private.in_org_scope(
  row_division_id uuid,
  row_command_id uuid
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT CASE private.auth_org_level()
    WHEN 'State' THEN true
    WHEN 'Division' THEN row_division_id = private.auth_division_id()
    WHEN 'Command' THEN
      row_division_id = private.auth_division_id()
      AND EXISTS (
        SELECT 1
        FROM public.command AS target_command
        WHERE target_command.id = row_command_id
          AND target_command.division_id = private.auth_division_id()
          AND (
            target_command.id = private.auth_command_id()
            OR target_command.parent_command_id = private.auth_command_id()
          )
      )
    ELSE false
  END;
$function$;

DROP POLICY IF EXISTS incident_insert_admin_or_same_department ON public.incident;
CREATE POLICY incident_insert_admin_or_same_department
ON public.incident
FOR INSERT TO authenticated
WITH CHECK (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR (
      private.auth_access_scope() = 'full'
      AND private.in_org_scope(division_id, command_id)
    )
    OR (
      private.auth_access_scope() = 'department'
      AND department = private.auth_department()
      AND private.in_org_scope(division_id, command_id)
    )
    OR (
      private.auth_access_scope() = 'officer'
      AND private.auth_org_level() = 'Command'
      AND created_by = (SELECT auth.uid())
      AND private.in_org_scope(division_id, command_id)
    )
  )
);

DROP POLICY IF EXISTS incident_read_admin_department_or_citizen_sourced ON public.incident;
CREATE POLICY incident_read_admin_department_or_citizen_sourced
ON public.incident
FOR SELECT TO authenticated
USING (
  private.is_admin()
  OR (
    private.auth_access_scope() = 'full'
    AND private.in_org_scope(division_id, command_id)
  )
  OR (
    private.auth_access_scope() = 'department'
    AND department = private.auth_department()
    AND private.in_org_scope(division_id, command_id)
  )
  OR (
    private.auth_access_scope() = 'officer'
    AND private.auth_org_level() = 'Command'
    AND created_by = (SELECT auth.uid())
    AND private.in_org_scope(division_id, command_id)
  )
);

DROP POLICY IF EXISTS incident_update_admin_or_same_department ON public.incident;
CREATE POLICY incident_update_admin_or_same_department
ON public.incident
FOR UPDATE TO authenticated
USING (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR (
      private.auth_access_scope() = 'full'
      AND private.in_org_scope(division_id, command_id)
    )
    OR (
      private.auth_access_scope() = 'department'
      AND department = private.auth_department()
      AND private.in_org_scope(division_id, command_id)
    )
    OR (
      private.auth_access_scope() = 'officer'
      AND private.auth_org_level() = 'Command'
      AND created_by = (SELECT auth.uid())
      AND private.in_org_scope(division_id, command_id)
    )
  )
)
WITH CHECK (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR (
      private.auth_access_scope() = 'full'
      AND private.in_org_scope(division_id, command_id)
    )
    OR (
      private.auth_access_scope() = 'department'
      AND department = private.auth_department()
      AND private.in_org_scope(division_id, command_id)
    )
    OR (
      private.auth_access_scope() = 'officer'
      AND private.auth_org_level() = 'Command'
      AND created_by = (SELECT auth.uid())
      AND private.in_org_scope(division_id, command_id)
    )
  )
);

DROP POLICY IF EXISTS case_insert_admin_or_same_department ON public.case;
CREATE POLICY case_insert_admin_or_same_department
ON public.case
FOR INSERT TO authenticated
WITH CHECK (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR (
      private.auth_access_scope() = 'full'
      AND private.in_org_scope(division_id, command_id)
    )
    OR (
      private.auth_access_scope() = 'department'
      AND department = private.auth_department()
      AND private.in_org_scope(division_id, command_id)
    )
    OR (
      private.auth_access_scope() = 'officer'
      AND private.auth_org_level() = 'Command'
      AND created_by = (SELECT auth.uid())
      AND private.in_org_scope(division_id, command_id)
    )
  )
);

DROP POLICY IF EXISTS case_read_admin_or_same_department ON public.case;
CREATE POLICY case_read_admin_or_same_department
ON public.case
FOR SELECT TO authenticated
USING (
  private.is_admin()
  OR (
    private.auth_access_scope() = 'full'
    AND private.in_org_scope(division_id, command_id)
  )
  OR (
    private.auth_access_scope() = 'department'
    AND department = private.auth_department()
    AND private.in_org_scope(division_id, command_id)
  )
  OR (
    private.auth_access_scope() = 'officer'
    AND private.auth_org_level() = 'Command'
    AND created_by = (SELECT auth.uid())
    AND private.in_org_scope(division_id, command_id)
  )
);

DROP POLICY IF EXISTS case_update_admin_or_same_department ON public.case;
CREATE POLICY case_update_admin_or_same_department
ON public.case
FOR UPDATE TO authenticated
USING (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR (
      private.auth_access_scope() = 'full'
      AND private.in_org_scope(division_id, command_id)
    )
    OR (
      private.auth_access_scope() = 'department'
      AND department = private.auth_department()
      AND private.in_org_scope(division_id, command_id)
    )
    OR (
      private.auth_access_scope() = 'officer'
      AND private.auth_org_level() = 'Command'
      AND created_by = (SELECT auth.uid())
      AND private.in_org_scope(division_id, command_id)
    )
  )
)
WITH CHECK (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR (
      private.auth_access_scope() = 'full'
      AND private.in_org_scope(division_id, command_id)
    )
    OR (
      private.auth_access_scope() = 'department'
      AND department = private.auth_department()
      AND private.in_org_scope(division_id, command_id)
    )
    OR (
      private.auth_access_scope() = 'officer'
      AND private.auth_org_level() = 'Command'
      AND created_by = (SELECT auth.uid())
      AND private.in_org_scope(division_id, command_id)
    )
  )
);
