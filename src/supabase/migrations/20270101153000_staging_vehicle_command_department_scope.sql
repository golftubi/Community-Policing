-- Give fleet assets canonical Command/Division/department ownership.
ALTER TABLE public.vehicle ADD COLUMN IF NOT EXISTS division_id uuid;
ALTER TABLE public.vehicle ADD COLUMN IF NOT EXISTS command_id uuid;
ALTER TABLE public.vehicle ADD COLUMN IF NOT EXISTS department text;

ALTER TABLE public.vehicle
  ADD CONSTRAINT vehicle_division_id_fkey FOREIGN KEY (division_id) REFERENCES public.division(id);
ALTER TABLE public.vehicle
  ADD CONSTRAINT vehicle_command_division_fkey FOREIGN KEY (command_id,division_id)
  REFERENCES public.command(id,division_id);

ALTER TABLE public.vehicle
  ADD CONSTRAINT vehicle_department_allowed CHECK (department IS NULL OR department IN ('Admin','Intelligence','Operations','Provost','Parade'));

CREATE INDEX IF NOT EXISTS vehicle_division_id_idx ON public.vehicle(division_id);
CREATE INDEX IF NOT EXISTS vehicle_command_id_idx ON public.vehicle(command_id);
CREATE INDEX IF NOT EXISTS vehicle_department_scope_idx ON public.vehicle(department,division_id,command_id);

DROP POLICY IF EXISTS vehicle_delete_admin_only ON public.vehicle;
DROP POLICY IF EXISTS vehicle_insert_admin_only ON public.vehicle;
DROP POLICY IF EXISTS vehicle_read_admin_ops ON public.vehicle;
DROP POLICY IF EXISTS vehicle_update_admin_ops ON public.vehicle;

CREATE POLICY vehicle_read_scoped ON public.vehicle
FOR SELECT TO authenticated
USING (private.can_access_scoped_department_resource(department,division_id,command_id));

-- Vehicle registration remains administrator-managed; it must be assigned to a valid
-- department and Command before it becomes available to scoped operational users.
CREATE POLICY vehicle_insert_admin_only ON public.vehicle
FOR INSERT TO authenticated
WITH CHECK (
  NOT private.auth_read_only()
  AND private.is_admin()
  AND department IN ('Admin','Intelligence','Operations','Provost','Parade')
  AND division_id IS NOT NULL
  AND command_id IS NOT NULL
);

CREATE POLICY vehicle_update_scoped ON public.vehicle
FOR UPDATE TO authenticated
USING (
  NOT private.auth_read_only()
  AND private.can_access_scoped_department_resource(department,division_id,command_id)
)
WITH CHECK (
  NOT private.auth_read_only()
  AND private.can_access_scoped_department_resource(department,division_id,command_id)
);

CREATE POLICY vehicle_delete_admin_only ON public.vehicle
FOR DELETE TO authenticated
USING (NOT private.auth_read_only() AND private.is_admin());
