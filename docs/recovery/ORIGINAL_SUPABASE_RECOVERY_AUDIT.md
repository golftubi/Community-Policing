# Original Supabase Recovery Audit

**Project:** Community Policing  
**Original Supabase project ref:** `ckrcqevyxbvfzeirdbbv`  
**Audit date:** 2026-12-26  
**Method:** Read-only catalog and configuration metadata inspection. No application rows were selected, exported, or copied. No DDL, DML, policy, setting, or deployment changes were made.

## Recovery status

- Original project responded with status `ACTIVE_HEALTHY`.
- Migration history: 35 applied migrations, from `20260914214442` to `20261123043009`.
- The migration listing returned version and name metadata, not the original SQL file contents. Migration source SQL is therefore **not yet recovered**.
- Current database type definitions were generated from `public` and `private` and saved at [original-database.types.ts](./original-database.types.ts).
- Original Edge Function `send-push` source, version 3, was recovered and saved at [send-push/index.ts](./edge-functions/send-push/index.ts). It has `verify_jwt=false`; its handler authenticates using a shared `x-push-secret` value stored in database configuration. Do not deploy it to staging until its secrets/configuration and invocation model are reviewed.

## Inventory

- 30 public application tables.
- RLS enabled on all 30 public tables.
- 93 public RLS policies across 28 tables.
- Two RLS-enabled tables have no policies: `officer_credential` and `push_config`. With no applicable policies, ordinary API roles are denied by default; service-role access is a separate trust boundary.
- 15 functions in `private` and 7 application functions in `public` (22 total).
- Four application triggers: incident routing, incident notification, notification push dispatch, and occurrence-book hash chaining.
- One Auth trigger: `auth.users` INSERT invokes `private.handle_new_user()`.
- Realtime publication includes `public.notification`.
- No Supabase Storage buckets were returned by the bucket inventory query.
- Extensions observed: `pg_net`, `pg_stat_statements`, `pgcrypto`, `plpgsql`, `supabase_vault`, `uuid-ossp`.

## Important security review items

1. `public.get_citizen_summary(p_phone)` is SECURITY DEFINER and executable by `anon`. It returns a citizen display name, points total, report count, verification flag and status based on a supplied phone number. Review enumeration resistance, rate limiting, disclosure necessity and consent before launch.
2. `public.submit_citizen_report(...)` is SECURITY DEFINER and executable by `anon`. This appears to be the intended public citizen-report entry point. Validate abuse controls, input constraints, media URL handling, duplicate submissions and reward-point integrity.
3. The `private` schema currently reports USAGE for `anon` and `authenticated`, and its SECURITY DEFINER functions report EXECUTE for those roles. Whether these functions are reachable through Supabase RPC also depends on the project's API-exposed-schema configuration. Confirm that `private` is not exposed through the Data API and revoke unnecessary function privileges in a separately reviewed migration if appropriate.
4. Public RLS policies are recorded with role `public`; their predicates must be reviewed individually. Do not infer that a policy is safe solely because RLS is enabled.
5. `send-push` has JWT verification disabled. Its custom-secret verification, secret rotation, database trigger caller and failure handling must be reviewed. Never copy the original webhook secret, VAPID private key, service-role key or other secret into Git.
6. `officer_credential` and `push_config` have no RLS policies. Verify that the API cannot expose these tables and that only the required trusted server-side path can access them.
7. The occurrence-book chain and incident-routing functions are security- and evidentiary-critical; preserve their exact definitions and test them in staging before considering any production release.

## Migration history

| Version | Name |
|---|---|
| 001 | profiles_and_auth_helpers |
| 002 | org_structure_division_command_station_officer |
| 003 | citizen_notification_audit_rewards |
| 004 | case_management |
| 005 | intelligence_module |
| 006 | surveillance_tech_assets |
| 007 | operations_vehicle_patrol_incident |
| 008 | lock_down_internal_functions |
| 009 | lock_down_internal_functions_fix |
| 010 | restore_execute_for_rls_policies |
| 011 | move_rls_helpers_to_private_schema |
| 012 | performance_fixes |
| 013 | create_super_admin_account |
| 014 | fix_auth_user_null_columns |
| 015 | add_source_id_tracking_columns |
| 016 | relax_officer_full_name_constraint |
| 017 | relax_officer_rank_constraint |
| 018 | citizen_portal_rpc_functions |
| 019 | fix_citizen_phone_unique |
| 020 | occurrence_book_v2 |
| 021 | fix_pgcrypto_search_path |
| 022 | expose_chain_verification |
| 023 | restrict_chain_verification_to_admin |
| 024 | add_incident_longitude |
| 025 | profile_org_scoping |
| 026 | officer_org_scoped_rls |
| 027 | incident_case_org_scoping |
| 028 | access_scope_tiers |
| 029 | police_role_and_readonly |
| 030 | gps_routing_and_incident_alerts |
| 031 | citizen_report_gps |
| 032 | fix_notification_values |
| 033 | web_push_backend |
| 034 | fix_push_endpoint_validation |
| 035 | pin_haversine_search_path |

## Important limitations

- The migration ledger is available, but the SQL source files were not returned by the migration-listing API. Current catalog state can be reconstructed, but it is not equivalent to recovering the original migration files or their historical sequence.
- Generated TypeScript types document public/private table and RPC interfaces; they do not encode RLS policies, triggers, grants, indexes or every database-side invariant.
- No production data, Auth users, passwords, push secrets, VAPID keys, citizen phone numbers, case records or incident records were exported.
- Do not treat this inventory as production security sign-off.

## Next controlled steps

1. Recover the exact migration SQL from the original source-control or backup location if available.
2. Capture full current DDL, indexes, foreign keys, grants, policies, functions and trigger definitions into versioned recovery artifacts.
3. Review Data API exposed schemas and function grants, especially `private` and the two anonymous citizen RPCs.
4. Reconcile the recovered frontend's calls with the actual database contracts.
5. Reconstruct the schema and policies in the isolated staging project only; do not copy production records or secrets.
6. Run authorization, tenant/org-scope, read-only, citizen portal, notification and occurrence-book integrity tests before any deployment decision.
