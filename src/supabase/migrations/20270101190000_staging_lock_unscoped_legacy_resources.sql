-- Lock down unscoped legacy resources until their ownership model is migrated.
-- The application no longer references public.station; retain the table for data-safe
-- dependency retirement, but stop exposing it as an operational directory.
DROP POLICY IF EXISTS station_read_any_authenticated ON public.station;
CREATE POLICY station_read_admin_only ON public.station
FOR SELECT TO authenticated
USING (private.is_admin());

COMMENT ON TABLE public.station IS
'Legacy compatibility table only. Command is the sole operational geographic entity. Do not add new application references; retire only after all database dependencies are migrated.';

-- The link-analysis table has no department/Division/Command ownership columns and
-- is not currently used by the frontend. Keep it administrator-only until a scoped
-- Intelligence relationship model and UI are implemented.
DROP POLICY IF EXISTS link_admin_intel_all ON public.link;
CREATE POLICY link_admin_only_all ON public.link
FOR ALL TO authenticated
USING (private.is_admin())
WITH CHECK (private.is_admin());

COMMENT ON TABLE public.link IS
'Unscoped legacy relationship table. Administrator-only pending Intelligence Department and geographic-scope migration.';
