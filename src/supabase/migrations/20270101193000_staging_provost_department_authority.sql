-- Reconcile the already-present Provost department and its authority labels
-- with the same audited RPC allowlist as the newly added Parade department.
DO $migration$
DECLARE
  v_definition text;
BEGIN
  SELECT pg_get_functiondef(
    'private.update_profile_access(uuid,text,text,text,text,uuid,uuid,text,boolean,text)'::regprocedure
  ) INTO v_definition;

  IF position('State Head - Provost' IN v_definition) > 0
     OR position('Division HOD - Provost' IN v_definition) > 0
     OR position('Command HOD - Provost' IN v_definition) > 0 THEN
    RAISE EXCEPTION 'Provost authority labels already exist; inspect before applying';
  END IF;

  v_definition := replace(v_definition,
    $old$'State Head - Admin', 'State Head - Intelligence', 'State Head - Operations', 'State Head - Parade',$old$,
    $new$'State Head - Admin', 'State Head - Intelligence', 'State Head - Operations', 'State Head - Provost', 'State Head - Parade',$new$);
  v_definition := replace(v_definition,
    $old$'Division HOD - Admin', 'Division HOD - Intelligence', 'Division HOD - Operations', 'Division HOD - Parade',$old$,
    $new$'Division HOD - Admin', 'Division HOD - Intelligence', 'Division HOD - Operations', 'Division HOD - Provost', 'Division HOD - Parade',$new$);
  v_definition := replace(v_definition,
    $old$'Command HOD - Admin', 'Command HOD - Intelligence', 'Command HOD - Operations', 'Command HOD - Parade',$old$,
    $new$'Command HOD - Admin', 'Command HOD - Intelligence', 'Command HOD - Operations', 'Command HOD - Provost', 'Command HOD - Parade',$new$);
  v_definition := replace(v_definition,
    $old$'Operations', 'Intelligence', 'Parade', 'Patrol Officer'$old$,
    $new$'Operations', 'Intelligence', 'Provost', 'Parade', 'Patrol Officer'$new$);
  v_definition := replace(v_definition,
    $old$'Admin', 'Operations', 'Intelligence', 'Parade')$old$,
    $new$'Admin', 'Operations', 'Intelligence', 'Provost', 'Parade')$new$);

  IF position('State Head - Provost' IN v_definition) = 0
     OR position('Division HOD - Provost' IN v_definition) = 0
     OR position('Command HOD - Provost' IN v_definition) = 0
     OR position($needle$'Provost'$needle$ IN v_definition) = 0 THEN
    RAISE EXCEPTION 'Could not safely extend all Provost allowlists; no change applied';
  END IF;

  EXECUTE v_definition;
END
$migration$;
