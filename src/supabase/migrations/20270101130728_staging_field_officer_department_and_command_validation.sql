-- Preserve the assigned department for field-officer profiles and require Command scope.
-- This is staging-only. Field officers remain limited by the existing officer RLS rules.

CREATE OR REPLACE FUNCTION private.update_profile_access(
  p_target_profile_id uuid,
  p_role text,
  p_access_scope text,
  p_department text,
  p_org_level text,
  p_division_id uuid,
  p_command_id uuid,
  p_police_role text,
  p_read_only boolean,
  p_reason text
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_actor_id uuid := auth.uid();
  v_actor_name text;
  v_actor_role text;
  v_target public.profiles%ROWTYPE;
  v_division_name text;
  v_command_name text;
  v_new_access_scope text := p_access_scope;
  v_new_department text := p_department;
  v_new_org_level text := p_org_level;
  v_new_division_id uuid := p_division_id;
  v_new_command_id uuid := p_command_id;
  v_new_police_role text := p_police_role;
BEGIN
  IF v_actor_id IS NULL OR NOT private.is_admin() THEN
    RAISE EXCEPTION 'Administrator access is required';
  END IF;

  IF p_target_profile_id IS NULL OR p_target_profile_id = v_actor_id THEN
    RAISE EXCEPTION 'Self-editing access settings is not permitted';
  END IF;

  IF p_reason IS NULL OR length(btrim(p_reason)) < 10 OR length(p_reason) > 500 THEN
    RAISE EXCEPTION 'A reason of 10 to 500 characters is required';
  END IF;

  IF p_role NOT IN ('user', 'admin') THEN
    RAISE EXCEPTION 'Invalid application role';
  END IF;

  SELECT * INTO v_target
  FROM public.profiles
  WHERE id = p_target_profile_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Target profile not found';
  END IF;

  IF v_target.role = 'admin' OR p_role = 'admin' THEN
    IF NOT private.is_project_security_owner() THEN
      RAISE EXCEPTION 'Only the authorised project security owner may grant or revoke administrator access';
    END IF;
  END IF;

  IF p_role = 'admin' THEN
    v_new_access_scope := 'full';
    v_new_department := NULL;
    v_new_org_level := 'State';
    v_new_division_id := NULL;
    v_new_command_id := NULL;
    v_new_police_role := 'Super Admin';
  ELSE
    IF p_access_scope NOT IN ('full', 'department', 'officer') THEN
      RAISE EXCEPTION 'Invalid access scope';
    END IF;
    IF p_org_level NOT IN ('State', 'Division', 'Command') THEN
      RAISE EXCEPTION 'Invalid organisational level';
    END IF;
    IF p_police_role NOT IN (
      'Operations', 'Intelligence', 'Provost', 'Parade', 'Patrol Officer', 'Command Officer', 'Read-only Auditor'
    ) AND p_police_role NOT IN (
      'State Head - Admin', 'State Head - Intelligence', 'State Head - Operations', 'State Head - Provost', 'State Head - Parade',
      'Divisional Commander', 'Deputy Divisional Commander', 'Assistant Divisional Commander',
      'Division HOD - Admin', 'Division HOD - Intelligence', 'Division HOD - Operations', 'Division HOD - Provost', 'Division HOD - Parade',
      'Corps Superintendent', 'Deputy Corps Superintendent',
      'Command HOD - Admin', 'Command HOD - Intelligence', 'Command HOD - Operations', 'Command HOD - Provost', 'Command HOD - Parade',
      'Command Officer', 'Assistant', 'Field Officer - Intelligence', 'Field Officer - Operations'
    ) THEN
      RAISE EXCEPTION 'Invalid application role label';
    END IF;

    IF p_access_scope IN ('department', 'officer') THEN
      IF p_department NOT IN ('Admin', 'Operations', 'Intelligence', 'Provost', 'Parade') THEN
        RAISE EXCEPTION 'A valid department is required for department-scoped and field-officer access';
      END IF;
      v_new_department := p_department;
    ELSE
      v_new_department := NULL;
    END IF;

    IF p_access_scope = 'officer' AND p_org_level <> 'Command' THEN
      RAISE EXCEPTION 'Field-officer access must be assigned to a Command';
    END IF;

    IF p_org_level = 'State' THEN
      v_new_division_id := NULL;
      v_new_command_id := NULL;
    ELSIF p_org_level = 'Division' THEN
      IF p_division_id IS NULL THEN
        RAISE EXCEPTION 'A Division must be selected';
      END IF;
      IF NOT EXISTS (SELECT 1 FROM public.division d WHERE d.id = p_division_id) THEN
        RAISE EXCEPTION 'Selected Division does not exist';
      END IF;
      v_new_command_id := NULL;
    ELSE
      IF p_division_id IS NULL OR p_command_id IS NULL THEN
        RAISE EXCEPTION 'A Division and Command must be selected';
      END IF;
      IF NOT EXISTS (
        SELECT 1 FROM public.command c
        WHERE c.id = p_command_id AND c.division_id = p_division_id
      ) THEN
        RAISE EXCEPTION 'Selected Command does not belong to the selected Division';
      END IF;
    END IF;
  END IF;

  SELECT p.full_name, p.role INTO v_actor_name, v_actor_role
  FROM public.profiles p WHERE p.id = v_actor_id;

  SELECT d.name INTO v_division_name
  FROM public.division d WHERE d.id = v_new_division_id;

  SELECT c.name INTO v_command_name
  FROM public.command c WHERE c.id = v_new_command_id;

  UPDATE public.profiles
  SET role = p_role,
      access_scope = v_new_access_scope,
      department = v_new_department,
      org_level = v_new_org_level,
      division_id = v_new_division_id,
      division_name = v_division_name,
      command_id = v_new_command_id,
      command_name = v_command_name,
      police_role = v_new_police_role,
      read_only = coalesce(p_read_only, false),
      updated_at = now()
  WHERE id = p_target_profile_id;

  INSERT INTO public.audit_log (
    action, actor_id, actor_name, actor_role, entity, entity_id,
    department, division_id, command_id, scope_source, details, severity
  ) VALUES (
    'PROFILE_ACCESS_UPDATED', v_actor_id,
    coalesce(v_actor_name, 'Unknown administrator'), v_actor_role,
    'profiles', p_target_profile_id::text,
    v_new_department, v_new_division_id, v_new_command_id,
    'admin_access_management',
    jsonb_build_object(
      'reason', btrim(p_reason),
      'before', jsonb_build_object(
        'role', v_target.role, 'access_scope', v_target.access_scope,
        'department', v_target.department, 'org_level', v_target.org_level,
        'division_id', v_target.division_id, 'command_id', v_target.command_id,
        'police_role', v_target.police_role, 'read_only', v_target.read_only
      ),
      'after', jsonb_build_object(
        'role', p_role, 'access_scope', v_new_access_scope,
        'department', v_new_department, 'org_level', v_new_org_level,
        'division_id', v_new_division_id, 'command_id', v_new_command_id,
        'police_role', v_new_police_role, 'read_only', coalesce(p_read_only, false)
      )
    )::text,
    CASE WHEN p_role = 'admin' OR v_target.role = 'admin' THEN 'Warning' ELSE 'Info' END
  );

  RETURN true;
END;
$function$;
