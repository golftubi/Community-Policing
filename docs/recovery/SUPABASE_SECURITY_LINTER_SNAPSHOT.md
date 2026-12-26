# Supabase Security Linter Snapshot — Production (Read-only)

Date: 2026-12-26
Project: Community Policing (ckrcqevyxbvfzeirdbbv)
Scope: Supabase security issue/linter metadata only. No configuration or database changes.

## Result

The Supabase security checks completed. The following warnings were returned:

1. **Public SECURITY DEFINER RPCs callable by anon (2 affected):** `public.get_citizen_summary(p_phone)` and `public.submit_citizen_report(...)`. Supabase explicitly identifies both as callable through `/rest/v1/rpc/...`. These endpoints need deliberate public-access design, abuse controls, privacy review, and regression tests. Do not simply revoke access without first confirming the citizen portal product requirement.
2. **SECURITY DEFINER RPCs callable by authenticated (7 affected):** `get_citizen_summary`, `get_push_public_key`, `remove_push_subscription`, `send_test_push`, `submit_citizen_report`, `upsert_push_subscription`, and `verify_occurrence_book_chain`. Review each function's purpose, caller authorization, and least-privilege requirements.
3. **Leaked-password protection disabled:** Supabase Auth's compromised-password protection is disabled. Enable and test in staging first; confirm user experience and recovery implications before production change.
4. **RLS enabled without policies (2 tables):** `public.officer_credential` and `public.push_config`. This is default-deny for ordinary roles, but confirm that this is intentional and that privileged access paths are constrained.

## Configuration visibility limitation

`get_project` confirmed the project is ACTIVE_HEALTHY and on PostgreSQL 17.12. The project metadata response did not expose API-exposed schema settings. A database query of `current_setting('pgrst.db_schemas', true)` returned NULL, so the exposed-schema configuration remains unverified. The Supabase security linter did, however, confirm the two public SECURITY DEFINER RPCs are reachable through PostgREST.

## Relationship to the security review

See `docs/recovery/ORIGINAL_DATABASE_SECURITY_REVIEW.md` for the potential critical self-service profile privilege-escalation path and broader authorization findings. The Supabase linter snapshot does not clear or disprove that finding.

## Safety

All checks were read-only. No production SQL changes, Auth changes, grants, policies, API settings, or Edge Function deployments were made.