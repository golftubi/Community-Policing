-- Case notes and evidence inherit the parent case's Department/Division/Command scope.
DROP POLICY IF EXISTS case_note_delete_admin_only ON public.case_note;
DROP POLICY IF EXISTS case_note_insert_admin_intel_ops ON public.case_note;
DROP POLICY IF EXISTS case_note_read_admin_intel_ops ON public.case_note;
DROP POLICY IF EXISTS case_note_update_admin_intel ON public.case_note;

CREATE POLICY case_note_read_case_scope ON public.case_note
FOR SELECT TO authenticated
USING (
  private.is_admin()
  OR EXISTS (
    SELECT 1 FROM public.case c
    WHERE c.id = case_note.case_id
      AND private.can_access_scoped_department_resource(c.department,c.division_id,c.command_id)
  )
);
CREATE POLICY case_note_insert_case_scope ON public.case_note
FOR INSERT TO authenticated
WITH CHECK (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR EXISTS (
      SELECT 1 FROM public.case c
      WHERE c.id = case_note.case_id
        AND private.can_access_scoped_department_resource(c.department,c.division_id,c.command_id)
    )
  )
);
CREATE POLICY case_note_update_case_scope ON public.case_note
FOR UPDATE TO authenticated
USING (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR EXISTS (
      SELECT 1 FROM public.case c
      WHERE c.id = case_note.case_id
        AND private.can_access_scoped_department_resource(c.department,c.division_id,c.command_id)
    )
  )
)
WITH CHECK (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR EXISTS (
      SELECT 1 FROM public.case c
      WHERE c.id = case_note.case_id
        AND private.can_access_scoped_department_resource(c.department,c.division_id,c.command_id)
    )
  )
);
CREATE POLICY case_note_delete_admin_only ON public.case_note
FOR DELETE TO authenticated
USING (NOT private.auth_read_only() AND private.is_admin());

DROP POLICY IF EXISTS evidence_delete_admin_only ON public.evidence;
DROP POLICY IF EXISTS evidence_insert_admin_intel_ops ON public.evidence;
DROP POLICY IF EXISTS evidence_read_admin_intel_ops ON public.evidence;
DROP POLICY IF EXISTS evidence_update_admin_intel ON public.evidence;

CREATE POLICY evidence_read_case_scope ON public.evidence
FOR SELECT TO authenticated
USING (
  private.is_admin()
  OR EXISTS (
    SELECT 1 FROM public.case c
    WHERE c.id = evidence.case_id
      AND private.can_access_scoped_department_resource(c.department,c.division_id,c.command_id)
  )
);
CREATE POLICY evidence_insert_case_scope ON public.evidence
FOR INSERT TO authenticated
WITH CHECK (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR EXISTS (
      SELECT 1 FROM public.case c
      WHERE c.id = evidence.case_id
        AND private.can_access_scoped_department_resource(c.department,c.division_id,c.command_id)
    )
  )
);
CREATE POLICY evidence_update_case_scope ON public.evidence
FOR UPDATE TO authenticated
USING (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR EXISTS (
      SELECT 1 FROM public.case c
      WHERE c.id = evidence.case_id
        AND private.can_access_scoped_department_resource(c.department,c.division_id,c.command_id)
    )
  )
)
WITH CHECK (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR EXISTS (
      SELECT 1 FROM public.case c
      WHERE c.id = evidence.case_id
        AND private.can_access_scoped_department_resource(c.department,c.division_id,c.command_id)
    )
  )
);
CREATE POLICY evidence_delete_admin_only ON public.evidence
FOR DELETE TO authenticated
USING (NOT private.auth_read_only() AND private.is_admin());
