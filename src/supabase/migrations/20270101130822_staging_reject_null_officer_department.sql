-- Tighten field-officer department validation in the staging profile access RPC.
-- PostgreSQL NULL NOT IN (...) evaluates to NULL, so explicitly reject NULL.

DO $migration$
DECLARE
  v_definition text;
  v_old text := 'IF p_department NOT IN (';
  v_new text := 'IF p_department IS NULL OR p_department NOT IN (';
BEGIN
  SELECT pg_get_functiondef(
    'private.update_profile_access(uuid,text,text,text,text,uuid,uuid,text,boolean,text)'::regprocedure
  ) INTO v_definition;

  IF position(v_old IN v_definition) = 0 THEN
    RAISE EXCEPTION 'Expected department validation clause was not found; refusing to alter function';
  END IF;

  v_definition := replace(v_definition, v_old, v_new);
  EXECUTE v_definition;
END;
$migration$;
