-- Add the missing department classification to surveillance/ANPR resources.
ALTER TABLE public.camera ADD COLUMN IF NOT EXISTS department text;
ALTER TABLE public.drone ADD COLUMN IF NOT EXISTS department text;
ALTER TABLE public.plate_scan ADD COLUMN IF NOT EXISTS department text;

ALTER TABLE public.camera
  ADD CONSTRAINT camera_department_allowed CHECK (department IS NULL OR department IN ('Admin','Intelligence','Operations','Provost','Parade'));
ALTER TABLE public.drone
  ADD CONSTRAINT drone_department_allowed CHECK (department IS NULL OR department IN ('Admin','Intelligence','Operations','Provost','Parade'));
ALTER TABLE public.plate_scan
  ADD CONSTRAINT plate_scan_department_allowed CHECK (department IS NULL OR department IN ('Admin','Intelligence','Operations','Provost','Parade'));

CREATE INDEX IF NOT EXISTS camera_department_scope_idx ON public.camera(department,division_id,command_id);
CREATE INDEX IF NOT EXISTS drone_department_scope_idx ON public.drone(department,division_id,command_id);
CREATE INDEX IF NOT EXISTS plate_scan_department_scope_idx ON public.plate_scan(department,division_id,command_id);

DROP POLICY IF EXISTS camera_delete_admin_only ON public.camera;
DROP POLICY IF EXISTS camera_insert_admin_ops ON public.camera;
DROP POLICY IF EXISTS camera_read_admin_ops_intel ON public.camera;
DROP POLICY IF EXISTS camera_update_admin_ops ON public.camera;
CREATE POLICY camera_read_scoped ON public.camera FOR SELECT TO authenticated
USING (private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY camera_insert_scoped ON public.camera FOR INSERT TO authenticated
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY camera_update_scoped ON public.camera FOR UPDATE TO authenticated
USING (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id))
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY camera_delete_admin_only ON public.camera FOR DELETE TO authenticated
USING (NOT private.auth_read_only() AND private.is_admin());

DROP POLICY IF EXISTS drone_delete_admin_only ON public.drone;
DROP POLICY IF EXISTS drone_insert_admin_ops ON public.drone;
DROP POLICY IF EXISTS drone_read_admin_ops_intel ON public.drone;
DROP POLICY IF EXISTS drone_update_admin_ops ON public.drone;
CREATE POLICY drone_read_scoped ON public.drone FOR SELECT TO authenticated
USING (private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY drone_insert_scoped ON public.drone FOR INSERT TO authenticated
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY drone_update_scoped ON public.drone FOR UPDATE TO authenticated
USING (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id))
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY drone_delete_admin_only ON public.drone FOR DELETE TO authenticated
USING (NOT private.auth_read_only() AND private.is_admin());

DROP POLICY IF EXISTS plate_scan_delete_admin_only ON public.plate_scan;
DROP POLICY IF EXISTS plate_scan_insert_admin_ops_intel ON public.plate_scan;
DROP POLICY IF EXISTS plate_scan_read_admin_ops_intel ON public.plate_scan;
DROP POLICY IF EXISTS plate_scan_update_admin_ops ON public.plate_scan;
CREATE POLICY plate_scan_read_scoped ON public.plate_scan FOR SELECT TO authenticated
USING (private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY plate_scan_insert_scoped ON public.plate_scan FOR INSERT TO authenticated
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY plate_scan_update_scoped ON public.plate_scan FOR UPDATE TO authenticated
USING (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id))
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY plate_scan_delete_admin_only ON public.plate_scan FOR DELETE TO authenticated
USING (NOT private.auth_read_only() AND private.is_admin());
