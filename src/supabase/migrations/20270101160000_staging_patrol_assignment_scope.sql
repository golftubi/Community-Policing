-- Derive patrol-assignment ownership from its source incident and enforce
-- Operations-department or full-Overwatch geographic scope.
ALTER TABLE public.patrol_assignment ADD COLUMN IF NOT EXISTS division_id uuid;
ALTER TABLE public.patrol_assignment ADD COLUMN IF NOT EXISTS command_id uuid;
ALTER TABLE public.patrol_assignment ADD COLUMN IF NOT EXISTS department text;

ALTER TABLE public.patrol_assignment
  ADD CONSTRAINT patrol_assignment_division_fkey FOREIGN KEY (division_id) REFERENCES public.division(id);
ALTER TABLE public.patrol_assignment
  ADD CONSTRAINT patrol_assignment_command_division_fkey FOREIGN KEY (command_id,division_id)
  REFERENCES public.command(id,division_id);
ALTER TABLE public.patrol_assignment
  ADD CONSTRAINT patrol_assignment_department_allowed CHECK (department IS NULL OR department IN ('Admin','Intelligence','Operations','Provost','Parade'));

CREATE INDEX IF NOT EXISTS patrol_assignment_division_id_idx ON public.patrol_assignment(division_id);
CREATE INDEX IF NOT EXISTS patrol_assignment_command_id_idx ON public.patrol_assignment(command_id);
CREATE INDEX IF NOT EXISTS patrol_assignment_department_scope_idx ON public.patrol_assignment(department,division_id,command_id);

CREATE OR REPLACE FUNCTION private.set_patrol_assignment_scope()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_incident record;
  v_vehicle record;
  v_officer record;
BEGIN
  SELECT i.division_id, i.command_id, i.department, i.title
    INTO v_incident
  FROM public.incident i
  WHERE i.id = NEW.incident_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'The source incident does not exist';
  END IF;
  IF v_incident.division_id IS NULL OR v_incident.command_id IS NULL THEN
    RAISE EXCEPTION 'The source incident must have a verified Division and Command before dispatch';
  END IF;
  IF v_incident.department IS NULL OR v_incident.department NOT IN ('Admin','Intelligence','Operations','Provost','Parade') THEN
    RAISE EXCEPTION 'The source incident must have a valid department classification before dispatch';
  END IF;

  NEW.division_id := v_incident.division_id;
  NEW.command_id := v_incident.command_id;
  NEW.department := v_incident.department;
  NEW.incident_title := coalesce(NEW.incident_title, v_incident.title);

  IF NEW.vehicle_id IS NOT NULL THEN
    SELECT v.division_id, v.command_id, v.department
      INTO v_vehicle
    FROM public.vehicle v
    WHERE v.id = NEW.vehicle_id;
    IF NOT FOUND OR NOT private.can_access_scoped_department_resource(v_vehicle.department,v_vehicle.division_id,v_vehicle.command_id) THEN
      RAISE EXCEPTION 'The selected vehicle is outside the caller''s authorized scope';
    END IF;
    IF v_vehicle.division_id <> v_incident.division_id THEN
      RAISE EXCEPTION 'The selected vehicle must belong to the incident Division';
    END IF;
  END IF;

  IF NEW.lead_officer_id IS NOT NULL THEN
    SELECT o.department, o.division_id, o.command_id
      INTO v_officer
    FROM public.officer o
    WHERE o.id = NEW.lead_officer_id;
    IF NOT FOUND OR v_officer.department <> 'Operations'
       OR NOT private.can_access_scoped_department_resource(v_officer.department,v_officer.division_id,v_officer.command_id) THEN
      RAISE EXCEPTION 'The selected lead officer is outside the caller''s authorized Operations scope';
    END IF;
    IF v_officer.division_id <> v_incident.division_id THEN
      RAISE EXCEPTION 'The lead officer must belong to the incident Division';
    END IF;
  END IF;

  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION private.set_patrol_assignment_scope() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS set_patrol_assignment_scope ON public.patrol_assignment;
CREATE TRIGGER set_patrol_assignment_scope
BEFORE INSERT OR UPDATE OF incident_id,vehicle_id,lead_officer_id
ON public.patrol_assignment
FOR EACH ROW EXECUTE FUNCTION private.set_patrol_assignment_scope();

ALTER TABLE public.patrol_assignment
  ALTER COLUMN division_id SET NOT NULL,
  ALTER COLUMN command_id SET NOT NULL,
  ALTER COLUMN department SET NOT NULL;

DROP POLICY IF EXISTS patrol_assignment_admin_ops_all ON public.patrol_assignment;
CREATE POLICY patrol_assignment_read_scoped ON public.patrol_assignment
FOR SELECT TO authenticated
USING (
  private.is_admin()
  OR (
    private.auth_access_scope() = 'full'
    AND private.in_org_scope(division_id,command_id)
  )
  OR (
    private.auth_access_scope() = 'department'
    AND private.auth_department() = 'Operations'
    AND department = 'Operations'
    AND private.in_org_scope(division_id,command_id)
  )
);
CREATE POLICY patrol_assignment_insert_scoped ON public.patrol_assignment
FOR INSERT TO authenticated
WITH CHECK (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR (
      private.auth_access_scope() = 'full'
      AND private.in_org_scope(division_id,command_id)
    )
    OR (
      private.auth_access_scope() = 'department'
      AND private.auth_department() = 'Operations'
      AND department = 'Operations'
      AND private.in_org_scope(division_id,command_id)
    )
  )
);
CREATE POLICY patrol_assignment_update_scoped ON public.patrol_assignment
FOR UPDATE TO authenticated
USING (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR (
      private.auth_access_scope() = 'full'
      AND private.in_org_scope(division_id,command_id)
    )
    OR (
      private.auth_access_scope() = 'department'
      AND private.auth_department() = 'Operations'
      AND department = 'Operations'
      AND private.in_org_scope(division_id,command_id)
    )
  )
)
WITH CHECK (
  NOT private.auth_read_only()
  AND (
    private.is_admin()
    OR (
      private.auth_access_scope() = 'full'
      AND private.in_org_scope(division_id,command_id)
    )
    OR (
      private.auth_access_scope() = 'department'
      AND private.auth_department() = 'Operations'
      AND department = 'Operations'
      AND private.in_org_scope(division_id,command_id)
    )
  )
);
CREATE POLICY patrol_assignment_delete_admin_only ON public.patrol_assignment
FOR DELETE TO authenticated
USING (NOT private.auth_read_only() AND private.is_admin());
