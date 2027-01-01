-- Keep the integrity verifier aligned with the Command-aware ledger hash.
CREATE OR REPLACE FUNCTION public.verify_occurrence_book_chain()
RETURNS TABLE(is_valid boolean, first_broken_entry bigint)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO '', 'extensions'
AS $function$
DECLARE
  r record;
  v_prev_hash text := encode(extensions.digest('OCCURRENCE_BOOK_GENESIS', 'sha256'), 'hex');
  v_expected text;
BEGIN
  IF NOT private.is_admin() THEN
    RAISE EXCEPTION 'Only admins may run an occurrence book integrity check.';
  END IF;

  FOR r IN SELECT * FROM public.occurrence_book ORDER BY entry_number ASC LOOP
    v_expected := encode(
      extensions.digest(
        v_prev_hash || '|' || r.entry_number::text || '|' || r.entry_type || '|' ||
        r.officer_name || '|' || r.command_id::text || '|' || r.command_name || '|' ||
        r.narrative || '|' || r.occurred_at::text,
        'sha256'
      ),
      'hex'
    );
    IF r.prev_hash IS DISTINCT FROM v_prev_hash OR r.entry_hash IS DISTINCT FROM v_expected THEN
      RETURN QUERY SELECT false, r.entry_number;
      RETURN;
    END IF;
    v_prev_hash := r.entry_hash;
  END LOOP;

  RETURN QUERY SELECT true, NULL::bigint;
END;
$function$;
