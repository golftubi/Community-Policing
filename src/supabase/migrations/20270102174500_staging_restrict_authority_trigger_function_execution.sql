-- The profile authority classifier is invoked only by its attached trigger.
-- Authenticated and anonymous clients must not be able to execute it directly.
REVOKE ALL ON FUNCTION private.derive_profile_authority_level() FROM PUBLIC;
REVOKE ALL ON FUNCTION private.derive_profile_authority_level() FROM anon, authenticated;
GRANT EXECUTE ON FUNCTION private.derive_profile_authority_level() TO postgres, service_role;
