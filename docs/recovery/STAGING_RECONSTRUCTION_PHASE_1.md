# Staging Reconstruction — Phase 1 Report

Date: 2026-12-26  
Staging project: `community-policing-staging` (`lyehnkjstbdvpkikvgfm`)  
Git branch: `qa/staging-recovery`

## Scope and boundary

This phase reconstructed the current production database structure into the isolated staging project using read-only PostgreSQL catalog metadata. No production data, Auth users, credentials, push keys, webhook secrets, or operational records were copied. Production was not modified.

This is a new current-state baseline, not a recreation of the original 35 historical migration SQL files.

## Structural verification

| Check | Production | Staging |
|---|---:|---:|
| Public tables | 30 | 30 |
| RLS enabled | 30 | 30 |
| Constraints | 105 | 105 |
| Foreign keys | 3 | 3 |
| Indexes | 51 | 51 |

All 30 staging tables were verified empty after the synthetic trigger tests.

## Staging migrations

1. `20261226160000_staging_schema_baseline.sql` — tables, sequence, constraints, indexes, RLS enabled, no client grants.
2. `20261226163000_secure_profile_authorization.sql` — administrator-only profile updates.
3. `20261226170000_staging_rls_and_least_privilege.sql` — helper functions, reviewed policies, explicit least-privilege grants.
4. `20261226173000_staging_core_triggers_and_integrity.sql` — Auth profile provisioning, incident routing/notification, occurrence-book chain and verification.

## Authorization hardening applied in staging

- Removed the original self-update profile policy. A user can read their own profile but cannot update their own profile.
- Profile updates require `private.is_admin()`, which checks `role = 'admin'` and `read_only = false`; both USING and WITH CHECK are present.
- The UI's operational role choices are stored in `profiles.police_role`. The staging `private.auth_role()` helper reads `police_role`, not the account-level `role` field. This aligns policy checks for Operations and Intelligence with the recovered Admin UI contract.
- All client-facing policies target `authenticated`, not `public`.
- Every write policy includes a server-side `auth_read_only()` guard. All UPDATE policies have explicit WITH CHECK expressions to prevent row scope reassignment.
- Removed the global incident SELECT exception for `source = 'Citizen'`; citizen-origin incidents now require the same organisation/department/officer scope checks as other incidents.
- Removed authenticated client INSERT access to `audit_log`. Authenticated clients have SELECT only; no INSERT, UPDATE or DELETE grant.
- Restricted notification UPDATE to the `read` column only. This prevents clients from altering delivery state, emergency flags, recipients or message content.
- `officer_credential` and `push_config` remain RLS-enabled with no client policies and no anon/authenticated table grants.
- No table or sequence privileges are granted to `anon`.

## Core trigger and integrity tests

Synthetic-only staging tests were run and cleaned up:

- Incident routing: GPS and written-address match both resolved to the synthetic QA command; routing was confirmed.
- Occurrence Book: genesis hash and entry hash independently verified.
- Integrity RPC: a non-admin authenticated context was denied with the expected “Only admins may run an occurrence book integrity check” exception.
- Synthetic command, incident and Occurrence Book test rows were deleted; remaining test-row counts are zero.

The occurrence-book insert trigger now takes a transaction-scoped advisory lock before reading the previous hash, serializing concurrent inserts and preventing concurrent chain forks.

## Push delivery deliberately deferred

The original `notification_push_after_insert` trigger and `private.push_dispatch()` were not installed in staging. The staging project has no Edge Functions deployed and no push credentials or webhook secrets were copied. Push delivery must be implemented later with staging-only credentials and a separately reviewed Edge Function deployment.

## Current security linter status

- No anonymous SECURITY DEFINER function warning remains in staging.
- One warning remains for `public.verify_occurrence_book_chain()`, which is intentionally callable by authenticated users but enforces an administrator check in the function body. A non-admin denial test passed.
- Two informational warnings remain for `officer_credential` and `push_config` having RLS enabled without policies. This is intentional at this stage; both tables have zero anon/authenticated table grants.

## Remaining test gates

1. Create synthetic Auth accounts through the supported Supabase Auth Admin workflow; no Auth-user creation tool was available in the current connector.
2. Run real authenticated API tests for Admin, Operations, Intelligence, read-only, department scope, division scope, command scope and ordinary user.
3. Verify profile self-escalation is denied through PostgREST with a real synthetic authenticated user.
4. Verify cross-division/cross-command reads and writes are denied.
5. Test incident/case/evidence/notification/Occurrence Book flows with role-specific synthetic accounts.
6. Review and deploy the staging push Edge Function separately; no production push configuration may be reused.
7. Review citizen anonymous RPCs and implement privacy/abuse controls before enabling any anonymous citizen endpoint.

## Production safety statement

Production project `ckrcqevyxbvfzeirdbbv` remained read-only throughout this phase. No production DDL, DML, grants, RLS policies, Auth settings, Edge Function deployments, or application data changes were made.
