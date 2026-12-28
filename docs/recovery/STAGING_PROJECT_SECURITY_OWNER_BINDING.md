# Staging Project/Security Owner Binding

**Status:** Owner binding implemented in isolated staging; no provisioners appointed  
**Project:** `community-policing-staging` (`lyehnkjstbdvpkikvgfm`)  
**Branch:** `qa/staging-recovery`  
**Production:** out of scope and untouched

## Purpose

Bind the formally designated Community Policing project/security owner to one confirmed Supabase Auth identity. The binding is held in a private database table keyed by the immutable Auth user UUID. It does not rely on editable profile fields, `user_metadata`, email text supplied by a browser, or a client-side role.

## Bootstrap identity

The migration binds the single confirmed staging Auth identity that was used for the successful staging login. The migration asserts the exact UUID and confirmed email before inserting the binding. The email is not stored in the owner registry. The account's UUID is stored only in the restricted staging database.

## Controls

- Private owner registry with a single-row constraint and a staging-only authority scope.
- RLS enabled and forced; no table privileges granted to `public`, `anon`, `authenticated`, or `service_role`.
- `private.is_project_security_owner()` checks `auth.uid()` against the active registry row.
- The check function is SECURITY DEFINER with an empty search path and is executable only by authenticated users.
- Owner authority is limited to staging provisioner governance.
- Owner audit events are append-only; UPDATE, DELETE and TRUNCATE are rejected.
- No owner-editing or provisioner-appointment client RPC is introduced in this migration.
- No provisioner account is appointed and no provisioner allowlist row is created.

## Verification required

After applying the migration, verify:
1. Exactly one active owner binding exists and matches the expected Auth UUID.
2. Exactly one `owner_bound` audit event exists.
3. Authenticated owner identity check returns true when evaluated with the owner's JWT; a different authenticated identity returns false.
4. Client roles cannot select or mutate the owner tables.
5. Audit UPDATE, DELETE and TRUNCATE are denied.
6. Provisioner allowlist remains empty.

A database-side JWT-claim simulation is useful as a unit test but does not replace a runtime test from the signed-in browser session. The staging UI does not yet expose owner administration actions.

## Scope and next gate

This binding does not appoint Provisioner A or B. Before implementing or executing appointment actions, separately record explicit approval of the two synthetic principals, the staging test window, the appointment/removal controls, fixture plan, independent evidence reviewer, and audit-retention treatment. Production use requires a separate security review and approval.
