-- Staging only: enforce lifecycle timestamps.
alter table private.officer_auth_identity
 add constraint officer_auth_identity_pending_expiry_check check (status<>'pending' or expires_at is not null),
 add constraint officer_auth_identity_cancelled_timestamp_check check (status<>'cancelled' or cancelled_at is not null);
