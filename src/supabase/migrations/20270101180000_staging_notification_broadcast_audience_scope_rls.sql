-- Prevent authenticated users from reading broadcasts outside their
-- assigned State / Division / Command and optional Department audience.
-- Personal notifications and explicitly global broadcasts remain visible.
-- This migration is staging-only.

DROP POLICY IF EXISTS notification_select_own_all_or_admin ON public.notification;

CREATE POLICY notification_select_own_scoped_or_admin
ON public.notification
FOR SELECT
TO authenticated
USING (
  user_id = (SELECT auth.uid())::text
  OR private.is_admin()
  OR (
    user_id = 'all'
    AND (
      CASE audience_level
        WHEN 'State' THEN true
        WHEN 'Division' THEN
          audience_division_id IS NOT NULL
          AND (
            private.auth_org_level() = 'State'
            OR private.auth_division_id() = audience_division_id
          )
        WHEN 'Command' THEN
          audience_division_id IS NOT NULL
          AND audience_command_id IS NOT NULL
          AND private.in_org_scope(audience_division_id, audience_command_id)
        WHEN 'Department' THEN
          audience_department IS NOT NULL
          AND (
            audience_division_id IS NULL
            OR private.auth_org_level() = 'State'
            OR private.auth_division_id() = audience_division_id
          )
          AND (
            audience_command_id IS NULL
            OR private.in_org_scope(audience_division_id, audience_command_id)
          )
        ELSE
          audience_level IS NULL
          AND audience_division_id IS NULL
          AND audience_command_id IS NULL
          AND audience_department IS NULL
      END
    )
    AND (
      audience_department IS NULL
      OR private.auth_access_scope() = 'full'
      OR (
        private.auth_access_scope() IN ('department', 'officer')
        AND private.auth_department() = audience_department
      )
    )
  )
);
