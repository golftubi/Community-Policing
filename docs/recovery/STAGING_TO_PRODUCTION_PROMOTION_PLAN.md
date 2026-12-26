# Staging-to-Production Promotion and Cross-Account Migration Plan

**Project:** Community Policing Ops Console  
**Status:** Approved workflow design; no production action authorized  
**Date:** 2026-12-26  
**Working branch:** qa/staging-recovery

## 1. Decision

Staging findings and approved changes can be promoted to the original Supabase project even though it is held under a different Supabase account/organization. Supabase project account separation does not prevent PostgreSQL schema migrations. The operator must have authorized access to both projects.

Promotion will be migration-based and selective. We will not restore or clone the staging database over production, and we will not copy staging data into production.

## 2. Environment boundaries

| Environment | Supabase project ref | Purpose | Permitted work |
|---|---|---|---|
| Original production | `ckrcqevyxbvfzeirdbbv` | Live application | Read-only inspection until a separately approved production change |
| Isolated staging | `lyehnkjstbdvpkikvgfm` | Rebuild, remediation, synthetic QA | Schema changes, synthetic test data, policy/function tests |

The projects use separate Supabase account connections. Keep credentials, API keys, database passwords, service-role keys and secrets out of Git and chat.

## 3. What can be promoted

Promote only reviewed, tested, environment-independent changes, including:

- SQL migration files for tables, columns, constraints, indexes and relationships.
- RLS policies, grants and revokes.
- Authorization helper functions and controlled administrative RPCs.
- Trigger functions and triggers, after dependency and side-effect review.
- Reproducible configuration instructions and required Edge Function source, reviewed separately.
- Test suites, test evidence, security findings and operational runbooks.
- Frontend changes compatible with the approved production schema, only after separate deployment approval.

Do not promote staging test records, synthetic accounts, test credentials, staging URLs, staging secrets, or environment-specific configuration.

## 4. Promotion pipeline

1. **Staging implementation:** Make changes only in `qa/staging-recovery` and the isolated staging project.
2. **Migration source control:** Every database change must have a numbered SQL migration committed to the QA branch. Avoid undocumented dashboard-only edits.
3. **Staging verification:** Apply migrations to staging, run schema checks, RLS tests, function/trigger tests and frontend/API tests using synthetic identities and data.
4. **Production compatibility review:** Compare the proposed migration with the live production schema and migration history using read-only inspection. Do not assume staging migration history is identical to production history.
5. **Promotion package:** Prepare a release manifest listing exact migration filenames, purpose, dependencies, expected effects, preconditions, validation SQL, rollback/forward-fix plan and risks.
6. **Approval gate:** Present the exact package and target project for explicit approval. A general instruction to continue staging work is not approval to modify production.
7. **Production backup and window:** Before any approved production DDL, verify a current recoverable backup and agree a maintenance window where required. No paid plan or add-on may be enabled without approval.
8. **Controlled application:** Apply only the approved migration sequence to the original project through its own account connection. Never point staging credentials or commands at production.
9. **Post-change verification:** Verify object definitions, grants, RLS, constraints, triggers, application health and audit evidence. Do not query or export production citizen/officer/incident/case records for QA.
10. **Closeout:** Record applied migration versions, results, deviations and rollback/forward-fix outcome in the release manifest.

## 5. Important migration safeguards

- Do not use a full staging-to-production database restore. Staging is a reconstructed test environment and contains intentionally different security policies and no production data.
- Do not blindly replay staging's initial baseline migration on production. The original project already has its own schema and migration history.
- Treat the existing production migration history as authoritative for production. Staging migration timestamps are not proof that the same migrations have run in production.
- Generate production-specific additive/alterative migrations after comparing exact catalog state. Make migrations idempotent only where that is safe; do not hide unexpected schema drift.
- Review default privileges carefully. Supabase documents that restored objects can inherit target-project default privileges; grants must be explicitly verified.
- Review extensions, Auth triggers, Realtime publication membership, Edge Functions, Auth settings, Storage configuration and secrets separately. A SQL schema migration does not transfer all project-level settings or Edge Functions.
- Do not transfer Auth users or password hashes as part of this promotion workflow.
- Keep anonymous citizen RPCs disabled or unchanged until separately security-reviewed and approved.
- Keep push dispatch disabled in staging until a staging-only function and secret arrangement is intentionally configured. Production push secrets must never be copied to staging or Git.
- State Overwatch registry and profile authority assignment must be created through a separately reviewed, controlled bootstrap/succession procedure. Never create a global administrator by an ordinary client-side profile update.
- The hierarchy must be enforced in database RLS and server-side functions, not merely by hiding frontend navigation.

## 6. Specific gates for this project

The current staging reconstruction is structural and security work, not a production-ready release. Before any hierarchy migration is eligible for promotion, complete:

- Final authority-level model and protected State Overwatch registry.
- Geography and department ownership model for all protected records.
- Relationship/FK remediation and fail-closed behavior for unscoped/orphaned records.
- RLS policy redesign for all 30 public tables, including lookup tables, profiles, audit logs, notifications and surveillance/intelligence records.
- Controlled profile provisioning and role-change RPC; frontend Admin editor must use that approved server-side path rather than direct profile updates.
- Real authenticated API tests for State Overwatch, state department, divisional Overwatch, divisional department, command Overwatch, command department, officer and read-only roles.
- Cross-department, cross-division, cross-command, self-escalation, read-only write, unauthenticated and citizen RPC abuse tests.
- Audit-log integrity and occurrence-book chain regression tests.
- Edge Function, push and Realtime review.
- Independent review of migration order, privilege changes and rollback/forward-fix plan.

No synthetic Auth accounts should be created until the profile authority model and safe provisioning path are ready.

## 7. Current status

- Staging reconstruction phase 1 completed and documented.
- Staging schema parity checked for 30 public tables, 105 constraints, 3 foreign keys and 51 indexes.
- Core synthetic incident-routing and occurrence-book integrity tests passed; temporary test rows were removed.
- Hierarchical authorization design documented.
- Full hierarchy implementation, real authenticated API tests and production promotion are **not yet complete**.
- Original production Supabase remains read-only and unchanged.

## 8. Promotion approval record

For each proposed production release, record:

- Release ID and date.
- Exact migration filenames and commit SHA.
- Target project ref: `ckrcqevyxbvfzeirdbbv`.
- Backup/recovery confirmation.
- Explicit user approval reference.
- Operator and application timestamps.
- Pre-change and post-change verification results.
- Any rollback or forward-fix performed.

**Rule:** No production migration, deployment, data modification, Auth change, secret change or project setting change without separate explicit approval for that action.

## 9. Reference

Supabase documents cross-project database migration through logical backups and restores, and notes that project settings, Auth settings, Edge Functions, Storage objects and Realtime configuration may require separate handling. This project will use selective, reviewed migrations rather than a full restore because staging and production have different roles and must remain isolated.

- https://supabase.com/docs/guides/platform/migrating-within-supabase
- https://supabase.com/docs/guides/platform/migrating-within-supabase/backup-restore
- https://supabase.com/docs/reference/cli/supabase-config
