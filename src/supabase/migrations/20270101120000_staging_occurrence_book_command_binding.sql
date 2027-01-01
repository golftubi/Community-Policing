-- Bind the staging Occurrence Book to the sole operational entity: Command.
-- Legacy station columns are retained for rollback/history and are not used by the new UI.
ALTER TABLE public.occurrence_book
  ADD COLUMN command_id uuid,
  ADD COLUMN command_name text;

ALTER TABLE public.occurrence_book
  ADD CONSTRAINT occurrence_book_command_id_fkey
  FOREIGN KEY (command_id) REFERENCES public.command(id) ON DELETE RESTRICT;

CREATE INDEX occurrence_book_command_id_idx
  ON public.occurrence_book(command_id);

-- New ledger entries must carry a valid Command. NOT VALID preserves any historical
-- rows during migration while enforcing the invariant for all subsequent inserts/updates.
ALTER TABLE public.occurrence_book
  ADD CONSTRAINT occurrence_book_command_required
  CHECK (command_id IS NOT NULL) NOT VALID;

CREATE OR REPLACE FUNCTION private.occurrence_book_chain_hash()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO '', 'extensions'
AS $function$
DECLARE
  v_prev_hash text;
BEGIN
  PERFORM pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('community_policing_occurrence_book_chain', 0)
  );

  IF NEW.command_id IS NULL THEN
    RAISE EXCEPTION 'A Command must be selected for every new Occurrence Book entry'
      USING ERRCODE = '23502';
  END IF;

  SELECT c.name INTO NEW.command_name
  FROM public.command AS c
  WHERE c.id = NEW.command_id;

  IF NEW.command_name IS NULL THEN
    RAISE EXCEPTION 'The selected Command does not exist'
      USING ERRCODE = '23503';
  END IF;

  SELECT entry_hash INTO v_prev_hash
  FROM public.occurrence_book
  ORDER BY entry_number DESC
  LIMIT 1;

  IF v_prev_hash IS NULL THEN
    v_prev_hash := encode(extensions.digest('OCCURRENCE_BOOK_GENESIS', 'sha256'), 'hex');
  END IF;

  NEW.prev_hash := v_prev_hash;
  NEW.entry_hash := encode(
    extensions.digest(
      v_prev_hash || '|' || NEW.entry_number::text || '|' || NEW.entry_type || '|' ||
      NEW.officer_name || '|' || NEW.command_id::text || '|' || NEW.command_name || '|' ||
      NEW.narrative || '|' || NEW.occurred_at::text,
      'sha256'
    ),
    'hex'
  );
  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION private.occurrence_book_chain_hash() FROM PUBLIC, anon, authenticated;
