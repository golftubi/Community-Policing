-- Keep the Occurrence Book's existing Operations/Intelligence module gate,
-- while enforcing the approved department and Command/Division/State boundaries.
DROP POLICY IF EXISTS occurrence_book_insert_admin_ops_intel ON public.occurrence_book;
CREATE POLICY occurrence_book_insert_admin_ops_intel
ON public.occurrence_book
FOR INSERT TO authenticated
WITH CHECK (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR (
      private.auth_role() IN ('Operations','Intelligence')
      AND private.auth_access_scope() = 'full'
      AND EXISTS (
        SELECT 1
        FROM public.command AS c
        WHERE c.id = occurrence_book.command_id
          AND private.in_org_scope(c.division_id, c.id)
      )
    )
    OR (
      private.auth_role() IN ('Operations','Intelligence')
      AND private.auth_access_scope() = 'department'
      AND private.auth_department() = private.auth_role()
      AND EXISTS (
        SELECT 1
        FROM public.command AS c
        WHERE c.id = occurrence_book.command_id
          AND private.in_org_scope(c.division_id, c.id)
      )
    )
  )
);

DROP POLICY IF EXISTS occurrence_book_read_admin_ops_intel ON public.occurrence_book;
CREATE POLICY occurrence_book_read_admin_ops_intel
ON public.occurrence_book
FOR SELECT TO authenticated
USING (
  private.is_admin()
  OR (
    private.auth_role() IN ('Operations','Intelligence')
    AND private.auth_access_scope() = 'full'
    AND EXISTS (
      SELECT 1
      FROM public.command AS c
      WHERE c.id = occurrence_book.command_id
        AND private.in_org_scope(c.division_id, c.id)
    )
  )
  OR (
    private.auth_role() IN ('Operations','Intelligence')
    AND private.auth_access_scope() = 'department'
    AND private.auth_department() = private.auth_role()
    AND EXISTS (
      SELECT 1
      FROM public.command AS c
      WHERE c.id = occurrence_book.command_id
        AND private.in_org_scope(c.division_id, c.id)
    )
  )
);
