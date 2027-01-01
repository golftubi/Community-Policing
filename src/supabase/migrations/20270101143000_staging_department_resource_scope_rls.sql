-- Centralize the approved six-tier geographic + department rule for resources
-- that already carry both department and Command/Division ownership.
CREATE OR REPLACE FUNCTION private.can_access_scoped_department_resource(
  row_department text,
  row_division_id uuid,
  row_command_id uuid
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT CASE
    WHEN private.is_admin() THEN true
    WHEN row_department IS NULL
      OR row_department NOT IN ('Admin','Intelligence','Operations','Provost','Parade') THEN false
    WHEN private.auth_access_scope() = 'full'
      THEN private.in_org_scope(row_division_id, row_command_id)
    WHEN private.auth_access_scope() = 'department'
      THEN row_department = private.auth_department()
       AND private.in_org_scope(row_division_id, row_command_id)
    ELSE false
  END;
$function$;

GRANT EXECUTE ON FUNCTION private.can_access_scoped_department_resource(text,uuid,uuid) TO authenticated;

-- Body camera recordings: scoped by declared owning department and geography.
DROP POLICY IF EXISTS body_cam_recording_delete_admin_only ON public.body_cam_recording;
DROP POLICY IF EXISTS body_cam_recording_insert_admin_ops ON public.body_cam_recording;
DROP POLICY IF EXISTS body_cam_recording_read_admin_ops_intel ON public.body_cam_recording;
DROP POLICY IF EXISTS body_cam_recording_update_admin_ops ON public.body_cam_recording;
CREATE POLICY body_cam_recording_read_scoped ON public.body_cam_recording
FOR SELECT TO authenticated
USING (private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY body_cam_recording_insert_scoped ON public.body_cam_recording
FOR INSERT TO authenticated
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY body_cam_recording_update_scoped ON public.body_cam_recording
FOR UPDATE TO authenticated
USING (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id))
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY body_cam_recording_delete_admin_only ON public.body_cam_recording
FOR DELETE TO authenticated
USING (NOT private.auth_read_only() AND private.is_admin());

-- Drone missions: department and geographic ownership are explicit on the mission.
DROP POLICY IF EXISTS drone_mission_delete_admin_only ON public.drone_mission;
DROP POLICY IF EXISTS drone_mission_insert_admin_ops ON public.drone_mission;
DROP POLICY IF EXISTS drone_mission_read_admin_ops_intel ON public.drone_mission;
DROP POLICY IF EXISTS drone_mission_update_admin_ops ON public.drone_mission;
CREATE POLICY drone_mission_read_scoped ON public.drone_mission
FOR SELECT TO authenticated
USING (private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY drone_mission_insert_scoped ON public.drone_mission
FOR INSERT TO authenticated
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY drone_mission_update_scoped ON public.drone_mission
FOR UPDATE TO authenticated
USING (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id))
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY drone_mission_delete_admin_only ON public.drone_mission
FOR DELETE TO authenticated
USING (NOT private.auth_read_only() AND private.is_admin());

-- Informant records: remain department-sensitive, with Intelligence access through its department assignment.
DROP POLICY IF EXISTS informant_delete_admin_only ON public.informant;
DROP POLICY IF EXISTS informant_insert_admin_intel ON public.informant;
DROP POLICY IF EXISTS informant_read_admin_intel ON public.informant;
DROP POLICY IF EXISTS informant_update_admin_intel ON public.informant;
CREATE POLICY informant_read_scoped ON public.informant
FOR SELECT TO authenticated
USING (private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY informant_insert_scoped ON public.informant
FOR INSERT TO authenticated
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY informant_update_scoped ON public.informant
FOR UPDATE TO authenticated
USING (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id))
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY informant_delete_admin_only ON public.informant
FOR DELETE TO authenticated
USING (NOT private.auth_read_only() AND private.is_admin());

-- Reward points: access follows the assigned department and Command/Division.
DROP POLICY IF EXISTS reward_points_delete_admin_only ON public.reward_points;
DROP POLICY IF EXISTS reward_points_insert_admin_ops_intel ON public.reward_points;
DROP POLICY IF EXISTS reward_points_read_admin_ops_intel ON public.reward_points;
DROP POLICY IF EXISTS reward_points_update_admin_ops ON public.reward_points;
CREATE POLICY reward_points_read_scoped ON public.reward_points
FOR SELECT TO authenticated
USING (private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY reward_points_insert_scoped ON public.reward_points
FOR INSERT TO authenticated
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY reward_points_update_scoped ON public.reward_points
FOR UPDATE TO authenticated
USING (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id))
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY reward_points_delete_admin_only ON public.reward_points
FOR DELETE TO authenticated
USING (NOT private.auth_read_only() AND private.is_admin());

-- Surveillance records: department + geography are mandatory authorization dimensions.
DROP POLICY IF EXISTS surveillance_record_delete_admin_only ON public.surveillance_record;
DROP POLICY IF EXISTS surveillance_record_insert_admin_intel ON public.surveillance_record;
DROP POLICY IF EXISTS surveillance_record_read_admin_intel ON public.surveillance_record;
DROP POLICY IF EXISTS surveillance_record_update_admin_intel ON public.surveillance_record;
CREATE POLICY surveillance_record_read_scoped ON public.surveillance_record
FOR SELECT TO authenticated
USING (private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY surveillance_record_insert_scoped ON public.surveillance_record
FOR INSERT TO authenticated
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY surveillance_record_update_scoped ON public.surveillance_record
FOR UPDATE TO authenticated
USING (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id))
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY surveillance_record_delete_admin_only ON public.surveillance_record
FOR DELETE TO authenticated
USING (NOT private.auth_read_only() AND private.is_admin());

-- Suspects: replace broad ALL access with explicit scoped CRUD; deletion remains admin-only.
DROP POLICY IF EXISTS suspect_admin_intel_all ON public.suspect;
CREATE POLICY suspect_read_scoped ON public.suspect
FOR SELECT TO authenticated
USING (private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY suspect_insert_scoped ON public.suspect
FOR INSERT TO authenticated
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY suspect_update_scoped ON public.suspect
FOR UPDATE TO authenticated
USING (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id))
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY suspect_delete_admin_only ON public.suspect
FOR DELETE TO authenticated
USING (NOT private.auth_read_only() AND private.is_admin());

-- Watchlist: preserve admin-only deletion; enforce department and geographic boundaries elsewhere.
DROP POLICY IF EXISTS watchlist_delete_admin_only ON public.watchlist;
DROP POLICY IF EXISTS watchlist_insert_admin_intel ON public.watchlist;
DROP POLICY IF EXISTS watchlist_read_admin_intel_ops ON public.watchlist;
DROP POLICY IF EXISTS watchlist_update_admin_intel ON public.watchlist;
CREATE POLICY watchlist_read_scoped ON public.watchlist
FOR SELECT TO authenticated
USING (private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY watchlist_insert_scoped ON public.watchlist
FOR INSERT TO authenticated
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY watchlist_update_scoped ON public.watchlist
FOR UPDATE TO authenticated
USING (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id))
WITH CHECK (NOT private.auth_read_only() AND private.can_access_scoped_department_resource(department,division_id,command_id));
CREATE POLICY watchlist_delete_admin_only ON public.watchlist
FOR DELETE TO authenticated
USING (NOT private.auth_read_only() AND private.is_admin());
