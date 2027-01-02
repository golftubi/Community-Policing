-- Staging only: make the approved authority classification explicit.
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS authority_level text;

ALTER TABLE public.profiles
  DROP CONSTRAINT IF EXISTS profiles_authority_level_check;

ALTER TABLE public.profiles
  ADD CONSTRAINT profiles_authority_level_check
  CHECK (authority_level IS NULL OR authority_level IN (
    'super_admin',
    'state_overwatch',
    'state_department',
    'divisional_overwatch',
    'divisional_department',
    'command_overwatch',
    'command_department',
    'field_officer'
  ));

CREATE OR REPLACE FUNCTION private.derive_profile_authority_level()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF NEW.role = 'admin' THEN
    NEW.authority_level := 'super_admin';
  ELSIF NEW.access_scope = 'officer' THEN
    NEW.authority_level := 'field_officer';
  ELSIF NEW.access_scope = 'full' AND NEW.org_level = 'State' THEN
    NEW.authority_level := 'state_overwatch';
  ELSIF NEW.access_scope = 'department' AND NEW.org_level = 'State' THEN
    NEW.authority_level := 'state_department';
  ELSIF NEW.access_scope = 'full' AND NEW.org_level = 'Division' THEN
    NEW.authority_level := 'divisional_overwatch';
  ELSIF NEW.access_scope = 'department' AND NEW.org_level = 'Division' THEN
    NEW.authority_level := 'divisional_department';
  ELSIF NEW.access_scope = 'full' AND NEW.org_level = 'Command' THEN
    NEW.authority_level := 'command_overwatch';
  ELSIF NEW.access_scope = 'department' AND NEW.org_level = 'Command' THEN
    NEW.authority_level := 'command_department';
  ELSE
    NEW.authority_level := NULL;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS profiles_derive_authority_level ON public.profiles;
CREATE TRIGGER profiles_derive_authority_level
BEFORE INSERT OR UPDATE OF role, access_scope, org_level, department
ON public.profiles
FOR EACH ROW
EXECUTE FUNCTION private.derive_profile_authority_level();

-- Existing administrator accounts are classified as platform Super Admins.
-- This does not grant admin rights; it only labels accounts already marked admin.
UPDATE public.profiles
SET authority_level = 'super_admin'
WHERE role = 'admin' AND authority_level IS DISTINCT FROM 'super_admin';

COMMENT ON COLUMN public.profiles.authority_level IS
'Server-derived authority classification: Super Admin platform control, six Overwatch tiers, or restricted field officer. Never client-authoritative.';
