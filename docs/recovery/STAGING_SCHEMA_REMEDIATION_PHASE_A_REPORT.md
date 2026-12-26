# Community Policing — Staging Schema Remediation Phase A Report

**Date:** 2026-12-26  
**Environment:** Isolated staging only  
**Project ref:** `lyehnkjstbdvpkikvgfm`  
**Migration:** `20261226115840_staging_authority_and_scope_columns`  
**Migration file:** `supabase/migrations/20261226115840_staging_authority_and_scope_columns.sql`  
**Migration file commit:** `2dca99458dd7231dac25c50dd595bdad45b6fa22`

## Outcome

<badge>Applied successfully to staging</badge>

The additive schema foundation migration applied successfully. It did not change any existing RLS policies, assign authority to any profile, create Auth users, or insert application records.

## Changes applied

- Added nullable `profiles.authority_level`.
- Created `private.state_overwatch_registry` with a singleton-key constraint and a restrictive FK to `auth.users`.
- Enabled RLS on the registry and revoked all table privileges from PUBLIC, anon and authenticated.
- Added 50 nullable ownership, department, creator, typed-reference and notification-audience columns across operational tables.
- Created `public.suspect_case` with restrictive FKs to suspect and case, enabled RLS and revoked all client table privileges.
- Created 37 supporting indexes.

## Post-apply verification

| Check | Result |
|---|---:|
| `profiles.authority_level` exists | PASS |
| Private State Overwatch registry exists | PASS |
| `suspect_case` exists | PASS |
| New scope/ownership columns found | 50 |
| New supporting indexes found | 37 |
| RLS enabled on `suspect_case` | PASS |
| RLS enabled on private registry | PASS |
| anon/authenticated privileges on registry | 0 |
| anon/authenticated privileges on `suspect_case` | 0 |

## Security interpretation

- The State Overwatch registry is empty. No account has been designated.
- All new ownership fields are nullable. No geography or department has been inferred from legacy free-text labels.
- The new columns do not grant access; existing RLS and grants remain in force.
- `suspect_case` is inaccessible to client roles until an explicit scoped policy and grants are designed and tested.
- No production records, Auth users, passwords, secrets or citizen data were copied.
- No production database, Auth, project settings or deployment was changed.

## Next phase

Phase B is preflight relationship and geography validation in staging. It will:
1. Check candidate parent references for orphans and duplicates.
2. Validate command/division/station parent consistency.
3. Verify typed relationship candidates and existing uniqueness.
4. Identify all legacy fields that must remain display-only.
5. Produce an explicit quarantine rule for unscoped records.

Because staging has no production application data, zero orphan counts in staging will not prove production referential integrity. Production will remain read-only; production-specific compatibility checks will be performed only as part of a separately approved release package.

**Status:** Phase A complete in staging. Authorization helper, RLS replacement, account provisioning and production promotion remain incomplete and unsigned-off.
