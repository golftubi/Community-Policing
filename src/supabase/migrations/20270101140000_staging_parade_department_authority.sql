-- Add Parade to the canonical department values accepted by audited access management.
-- Preserve the existing RPC body and all authorization/audit logic; only extend allowlists.
DO $migration$
DECLARE
  v_definition text;
BEGIN
  SELECT pg_get_functiondef(
    'private.update_profile_access(uuid,text,text,text,text,uuid,uuid,text,boolean,text)'::regprocedure
  ) INTO v_definition;

  IF position('State Head - Parade' IN v_definition) > 0
     OR position('Division HOD - Parade' IN v_definition) > 0
     OR position('Command HOD - Parade' IN v_definition) > 0
     OR position('''Parade''' IN v_definition) > 0 THEN
    RAISE EXCEPTION 'Parade department values already appear in the access RPC; inspect before applying';
  END IF;

  v_definition := replace(
    v_definition,
    '''State Head - Admin'', ''State Head - Intelligence'', ''State Head - Operations'',',
    '''State Head - Admin'', ''State Head - Intelligence'', ''State Head - Operations'', ''State Head - Parade'','
  );
  v_definition := replace(
    v_definition,
    '''Division HOD - Admin'', ''Division HOD - Intelligence'', ''Division HOD - Operations'',',
    '''Division HOD - Admin'', ''Division HOD - Intelligence'', ''Division HOD - Operations'', ''Division HOD - Parade'','
  );
  v_definition := replace(
    v_definition,
    '''Command HOD - Admin'', ''Command HOD - Intelligence'', ''Command HOD - Operations'',',
    '''Command HOD - Admin'', ''Command HOD - Intelligence'', ''Command HOD - Operations'', ''Command HOD - Parade'','
  );
  v_definition := replace(
    v_definition,
    '''Operations', ''Intelligence', 'Patrol Officer'',
    '''Operations', ''Intelligence', ''Parade'', ''Patrol Officer'''
  );
  v_definition := replace(
    v_definition,
    '''Admin', ''Operations', ''Intelligence'')',
    '''Admin', ''Operations', ''Intelligence', ''Parade'')'
  );

  IF position('State Head - Parade' IN v_definition) = 0
     OR position('Division HOD - Parade' IN v_definition) = 0
     OR position('Command HOD - Parade' IN v_definition) = 0
     OR position('''Parade''' IN v_definition) = 0 THEN
    RAISE EXCEPTION 'Could not safely extend all Parade allowlists; no change applied';
  END IF;

  EXECUTE v_definition;
END
$migration$;
