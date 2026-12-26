# Staging Identity RPC Static Review and Remediation

Date: 2026-12-26

## Scope and safety
Read-only catalog review of the isolated Supabase staging project `lyehnkjstbdvpkikvgfm`, followed by one staging-only corrective migration. Production project, production data, Vercel deployments, and live users were not accessed or changed. No Auth users, officer identities, provisioners, or synthetic fixtures were created.

## Findings
- The four private identity workflow tables have RLS enabled and no direct SELECT/INSERT/UPDATE/DELETE privileges for anon, authenticated, or service_role.
- Identity event history has a BEFORE UPDATE OR DELETE trigger that raises an exception.
- Unique constraints enforce one identity record per Auth user and one per officer record.
- Lifecycle status, expiry, reason-code, reason-note, and approval constraints are present.
- Legacy RPC overloads remained in the catalog with EXECUTE revoked. Their presence could create avoidable PostgREST overload ambiguity, especially where the replacement RPC uses a default final parameter.
- The revocation approval RPC previously locked the action-request row before the identity row, while revocation request creation locks the identity row before inserting the action request. This inconsistent lock order presented a potential deadlock under concurrency.

## Remediation applied
Migration `20261226183313_staging_identity_rpc_overload_and_lock_order_fix`:
1. Dropped superseded signatures:
   - `request_officer_identity_link(uuid, uuid, text)`
   - `activate_officer_identity_link(uuid, text)`
   - `change_officer_identity_status(uuid, text, text)`
2. Replaced revocation approval with a consistent identity-row-then-action-request-row locking sequence, with action-request revalidation after locking.
3. Reapplied least-privilege RPC ACLs: authenticated only; anon and service_role denied.

## Verification
Post-migration catalog inspection confirmed only the current RPC signatures remain for the affected names; current functions are SECURITY DEFINER with an empty search_path, anon execution false, authenticated execution true, and service_role execution false.

## Remaining limitations / not signed off
- No runtime authenticated tests or concurrency stress tests were run because no approved provisioners or synthetic Auth accounts exist.
- Expiry is enforced at activation time; there is no scheduled expiry worker. Expired requests may remain labelled pending until an activation attempt records the expired transition.
- Revocation-request cancellation is now implemented: a different active provisioner must cancel, the original requester must remain active, the identity and action rows are locked in the consistent order, cancellation actor/time are stored, and an immutable audit event is written.
- No reactivation/recovery workflow exists. Do not reuse a revoked identity record for a replacement account without an approved recovery design.
- Provisioner appointment/removal authority and operational procedure remain unapproved. The provisioner allowlist remains empty.
- SECURITY DEFINER warnings remain subject to authenticated integration tests and formal review.

## Result
Static review remediation applied to staging only. The officer identity provisioning workflow is **not production-ready and not signed off**. Next gate: approve the appointing authority and test identities, then execute the synthetic authenticated QA suite and concurrency tests in staging.


## Revocation cancellation follow-up
Migration `20261226183501_staging_officer_identity_revocation_cancellation` adds cancellation actor/time fields and a consistency constraint, plus `public.cancel_officer_identity_revocation(uuid,text,text)`. Cancellation requires a different active provisioner from the requester, revalidates the requester remains active/writable, follows identity-then-action lock ordering, and writes an immutable event. Runtime tests remain pending; the allowlist remains empty.
