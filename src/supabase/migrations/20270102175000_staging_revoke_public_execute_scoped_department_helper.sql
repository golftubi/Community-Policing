-- Restrict the scoped department authorization helper to signed-in callers.
-- The private schema is not exposed to anon, but removing PUBLIC EXECUTE
-- makes the function's privilege boundary explicit and least-privilege.
REVOKE EXECUTE ON FUNCTION private.can_access_scoped_department_resource(text, uuid, uuid) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION private.can_access_scoped_department_resource(text, uuid, uuid) FROM anon;
GRANT EXECUTE ON FUNCTION private.can_access_scoped_department_resource(text, uuid, uuid) TO authenticated;
