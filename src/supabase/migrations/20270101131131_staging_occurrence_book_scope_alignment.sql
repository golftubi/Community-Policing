-- Align Occurrence Book access with the approved geographic and department scope model.
-- Full Overwatch can access the ledger across departments within its geographic scope.
-- Department-scoped access remains limited to Operations and Intelligence, using the
-- canonical profile department rather than the police-role display label.

DROP POLICY IF EXISTS occurrence_book_read_admin_ops_intel ON public.occurrence_book;
CREATE POLICY occurrence_book_read_admin_ops_intel
ON public.occurrence_book
FOR SELECT
TO authenticated
USING (
  private.is_admin()
  OR (
    private.auth_access_scope() = 'full'
    AND EXISTS (
      SELECT 1 FROM public.command c
      WHERE c.id = occurrence_book.command_id
        AND private.in_org_scope(c.division_id, c.id)
    )
  )
  OR (
    private.auth_access_scope() = 'department'
    AND private.auth_department() IN ('Operations', 'Intelligence')
    AND EXISTS (
      SELECT 1 FROM public.command c
      WHERE c.id = occurrence_book.command_id
        AND private.in_org_scope(c.division_id, c.id)
    )
  )
);

DROP POLICY IF EXISTS occurrence_book_insert_admin_ops_intel ON public.occurrence_book;
CREATE POLICY occurrence_book_insert_admin_ops_intel
ON public.occurrence_book
FOR INSERT
TO authenticated
WITH CHECK (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR (
      private.auth_access_scope() = 'full'
      AND EXISTS (
        SELECT 1 FROM public.command c
        WHERE c.id = occurrence_book.command_id
          AND private.in_org_scope(c.division_id, c.id)
      )
    )
    OR (
      private.auth_access_scope() = 'department'
      AND private.auth_department() IN ('Operations', 'Intelligence')
      AND EXISTS (
        SELECT 1 FROM public.command c
        WHERE c.id = occurrence_book.command_id
          AND private.in_org_scope(c.division_id, c.id)
      )
    )
  )
);
