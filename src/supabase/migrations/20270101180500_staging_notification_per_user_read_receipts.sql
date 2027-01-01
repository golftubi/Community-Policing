-- Store broadcast read state per recipient rather than on the shared notification row.
-- A shared user_id='all' notification must never be globally marked read by one recipient.
-- Receipt writes are permitted only for notifications visible to the authenticated user.

CREATE TABLE IF NOT EXISTS public.notification_read_receipt (
  notification_id uuid NOT NULL REFERENCES public.notification(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  read_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (notification_id, user_id)
);

CREATE INDEX IF NOT EXISTS notification_read_receipt_user_idx
  ON public.notification_read_receipt (user_id, notification_id);

ALTER TABLE public.notification_read_receipt ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.notification_read_receipt FROM anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.notification_read_receipt TO authenticated;

DROP POLICY IF EXISTS notification_receipt_select_own ON public.notification_read_receipt;
CREATE POLICY notification_receipt_select_own
ON public.notification_read_receipt
FOR SELECT TO authenticated
USING (user_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS notification_receipt_insert_visible_own ON public.notification_read_receipt;
CREATE POLICY notification_receipt_insert_visible_own
ON public.notification_read_receipt
FOR INSERT TO authenticated
WITH CHECK (
  user_id = (SELECT auth.uid())
  AND EXISTS (
    SELECT 1 FROM public.notification n
    WHERE n.id = notification_read_receipt.notification_id
  )
);

DROP POLICY IF EXISTS notification_receipt_update_visible_own ON public.notification_read_receipt;
CREATE POLICY notification_receipt_update_visible_own
ON public.notification_read_receipt
FOR UPDATE TO authenticated
USING (
  user_id = (SELECT auth.uid())
  AND EXISTS (
    SELECT 1 FROM public.notification n
    WHERE n.id = notification_read_receipt.notification_id
  )
)
WITH CHECK (
  user_id = (SELECT auth.uid())
  AND EXISTS (
    SELECT 1 FROM public.notification n
    WHERE n.id = notification_read_receipt.notification_id
  )
);

DROP POLICY IF EXISTS notification_receipt_delete_own ON public.notification_read_receipt;
CREATE POLICY notification_receipt_delete_own
ON public.notification_read_receipt
FOR DELETE TO authenticated
USING (user_id = (SELECT auth.uid()));
