# Staging Project/Security Owner Binding

**Status:** Owner binding implemented and database checks passed; browser-session integration test pending  
**Project:** `community-policing-staging` (`lyehnkjstbdvpkikvgfm`)  
**Branch:** `qa/staging-recovery`  
**Production:** out of scope and untouched

## Purpose and binding

The formally designated Community Policing project/security owner is bound to one confirmed staging Supabase Auth identity. The private registry stores the immutable Auth UUID, not an editable profile role, `user_metadata`, or browser-supplied email. The confirmed identity was the account used for the successful staging sign-in. Its UUID is intentionally kept out of public repository documentation.

The bootstrap operation asserts that the expected staging Auth identity exists and has a confirmed email before binding it. The binding is limited to `staging_provisioner_governance`; it does not confer general application administrator powers or production authority.

## Controls implemented

- Single-row owner registry with unique Auth UUID and staging-only authority scope.
- RLS enabled and forced on the owner registry and audit table.
- No table privileges for `public`, `anon`, `authenticated`, or `service_role`.
- `private.is_project_security_owner()` compares `auth.uid()` to the active registry row.
- The check function is SECURITY DEFINER with an empty search path and executable only by authenticated users.
- Owner audit events reject UPDATE, DELETE and TRUNCATE.
- No client-facing owner-edit or provisioner-appointment RPC has been added.
- No provisioner account has been appointed and the provisioner allowlist remains empty.

## Verification results

| Check | Result |
|---|---|
| Active owner bindings | 1 |
| Owner binding audit events | 1 `owner_bound` |
| Owner identity simulation using bound Auth UUID | `true` |
| Non-owner identity simulation | `false` |
| Authenticated client SELECT on owner registry | denied |
| Authenticated client INSERT on owner registry | denied |
| Authenticated client SELECT on owner audit | denied |
| Authenticated EXECUTE on owner check function | allowed |
| Provisioner allowlist rows | 0 |

The JWT-claim simulations are database unit checks. They do not replace a runtime test from the signed-in browser session. The staging UI does not yet expose owner administration actions.

## Next approval gate

This owner binding does not appoint Provisioner A or B. Before implementing or executing appointment actions, separately record explicit approval of the two synthetic principals, the staging test window, appointment/removal controls, fixture plan, independent evidence reviewer, and audit-retention treatment. Production use requires a separate security review and approval.
