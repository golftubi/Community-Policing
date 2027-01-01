-- Add Parade to the department values accepted by audited access management.
-- Reuse the live function definition and change only explicit allowlists.
DO $migration$
DECLARE
  v_definition text;
BEGIN
  SELECT pg_get_functiondef(
    'private.update_profile_access(uuid,text,text,text,text,uuid,uuid,text,boolean,text)'::regprocedure
  ) INTO v_definition;

  IF position('State Head - Parade' IN v_definition) > 0
     OR position('Division HOD - Parade' IN v_definition) > 0
     OR position('Command HOD - Parade' IN v_definition) > 0 THEN
    RAISE EXCEPTION 'Parade authority labels already exist; inspect before applying';
  END IF;

  v_definition := replace(v_definition,
    $old$'State Head - Admin', 'State Head - Intelligence', 'State Head - Operations',$old$,
    $new$'State Head - Admin', 'State Head - Intelligence', 'State Head - Operations', 'State Head - Parade',$new$);
  v_definition := replace(v_definition,
    $old$'Division HOD - Admin', 'Division HOD - Intelligence', 'Division HOD - Operations',$old$,
    $new$'Division HOD - Admin', 'Division HOD - Intelligence', 'Division HOD - Operations', 'Division HOD - Parade',$new$);
  v_definition := replace(v_definition,
    $old$'Command HOD - Admin', 'Command HOD - Intelligence', 'Command HOD - Operations',$old$,
    $new$'Command HOD - Admin', 'Command HOD - Intelligence', 'Command HOD - Operations', 'Command HOD - Parade',$new$);
  v_definition := replace(v_definition,
    $old$'Operations', 'Intelligence', 'Patrol Officer'$old$,
    $new$'Operations', 'Intelligence', 'Parade', 'Patrol Officer'$new$);
  v_definition := replace(v_definition,
    $old$'Admin', 'Operations', 'Intelligence')$old$,
    $new$'Admin', 'Operations', 'Intelligence', 'Parade')$new$);

  IF position('State Head - Parade' IN v_definition) = 0
     OR position('Division HOD - Parade' IN v_definition) = 0
     OR position('Command HOD - Parade' IN v_definition) = 0
     OR position($needle$'Parade'$needle$ IN v_definition) = 0 THEN
    RAISE EXCEPTION 'Could not safely extend all Parade allowlists; no change applied';
  END IF;

  EXECUTE v_definition;
END
$migration$;
