# Staging Implementation Phase — Officer Identity and Restricted Incident Intake

**Date:** 26 December 2026  
**Branch:** `qa/staging-recovery`  
**Environment:** Isolated Supabase staging project `lyehnkjstbdvpkikvgfm` only  
**Status:** Additive schema foundation applied and catalog-verified; application workflow not yet enabled

## 1. Scope

This phase implemented the database foundations that do not depend on the official Lagos State boundary dataset:

1. One-to-one protected mapping between a Supabase Auth identity and an officer personnel record.
2. Restricted incident intake with GPS accuracy, landmark and address evidence.
3. Append-only location review event history.

The implementation intentionally does not create officer accounts, activate mappings, accept live submissions, assign command jurisdiction, or expose the new tables to client roles.

## 2. Migrations applied to staging

| Applied version | Migration |
|---|---|
| `20261226142734` | `staging_officer_identity_and_restricted_incident_intake` |
| `20261226142750` | `staging_append_only_location_review_history` |

Matching migration files are committed under `src/supabase/migrations/` on `qa/staging-recovery`.

### 2.1 `private.officer_auth_identity`

- Auth user UUID is the primary key and references `auth.users(id)`.
- Officer UUID is unique and references `public.officer(id)`.
- Status constrained to pending, active, suspended or revoked.
- Active mappings require `linked_at`; suspended and revoked mappings require their respective timestamps.
- Both foreign keys use RESTRICT; identity or personnel deletion cannot silently cascade through the mapping.
- Unique officer constraint prevents a second login being linked to the same officer.
- No direct grants to anon or authenticated; RLS enabled.

This table is empty. No Auth users or personnel records were created or linked.

### 2.2 `private.incident_intake`

- Stores reporter Auth ID and officer ID as required foreign keys.
- Stores title, description, category and occurrence/receipt timestamps.
- Stores GPS latitude/longitude, reported accuracy and capture time.
- Stores landmark name/type/description and address description.
- Uses explicit location states: pending_location, provisional, confirmed and rejected.
- Candidate and confirmed division/command fields are separate.
- A confirmed state requires both confirmed command and division IDs plus a boundary dataset version.
- Unique reporter/idempotency key prevents duplicate intake submission from the same reporter.
- No direct grants to anon or authenticated; RLS enabled.

No boundary polygons are loaded. No resolver or submission RPC has been created, so this table cannot yet receive application submissions.

### 2.3 `private.incident_location_review_event`

- Records intake ID, actor, event type, previous/next status, reason, structured details and timestamp.
- Has an index for chronological review history per intake.
- Direct client privileges revoked; RLS enabled.
- A database trigger rejects UPDATE and DELETE, enforcing append-only review history for normal database operations.

No review events have been inserted.

## 3. Verification results

| Verification | Result |
|---|---|
| All three tables exist in private schema | PASS |
| RLS enabled on all three tables | PASS |
| anon SELECT/INSERT denied by privilege check | PASS |
| authenticated SELECT/INSERT denied by privilege check | PASS |
| service_role direct SELECT also not granted | PASS |
| One-to-one uniqueness and Auth/personnel foreign keys | PASS |
| Intake coordinate range and GPS-pair constraints | PASS |
| Confirmed location requires command, division and dataset version | PASS |
| Append-only review trigger installed and enabled | PASS |
| Migration history contains both applied versions | PASS |
| New authenticated SECURITY DEFINER warning | None observed |

The staging security advisor continues to report one pre-existing warning for `public.verify_occurrence_book_chain()`, which was present before this phase. It is outside the scope of these new tables and should be reviewed separately before production readiness. The linter also reports RLS-enabled/no-policy informational findings for deliberately closed tables; the new private tables are intentionally inaccessible until trusted server-side functions are implemented.

**Test limitation:** There are no synthetic Auth users or linked officer rows, so end-to-end authenticated identity, intake, and reviewer workflow tests have not been run. The trigger was verified in the catalog but not exercised against a real synthetic review event.

## 4. Explicitly not implemented

- No PostGIS installation.
- No geometry columns, boundary polygons or landmark registry.
- No geographic point-in-polygon resolver.
- No officer account provisioning service or Auth user creation.
- No mapping activation or officer login.
- No public incident promotion.
- No command/division reviewer assignments or reviewer permissions.
- No RLS changes to existing public application tables.
- No frontend or API submission integration.
- No production project access, data read, migration or deployment.

## 5. Next implementation steps

1. Design trusted server-side provisioning and identity-resolution functions; require current officer status and profile/personnel consistency on every sensitive operation.
2. Design a narrow authenticated intake wrapper that derives reporter identity from `auth.uid()`; do not expose table writes directly.
3. Implement a trusted location-review workflow with appointed reviewer roles, without assuming those appointments exist.
4. Implement the versioned boundary registry and PostGIS geometry/import only after official data provenance and approval are received.
5. Add synthetic Auth users and synthetic officer fixtures in staging only through a trusted provisioning path.
6. Exercise negative API/RLS tests, idempotency, append-only history, transfer/suspension and geographic boundary-edge cases.
7. Review the existing occurrence-book SECURITY DEFINER warning and other staging advisor findings before any production promotion proposal.

## 6. Safety statement

All changes in this phase were additive and applied only to the isolated staging Supabase project. Production Supabase, production Vercel, and live application data remain untouched. No paid services or external resources were purchased. No officer accounts were created.
