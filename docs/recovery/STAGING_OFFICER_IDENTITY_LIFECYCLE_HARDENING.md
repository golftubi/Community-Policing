# Staging Officer Identity Lifecycle Hardening

**Environment:** isolated Supabase staging project `community-policing-staging` (`lyehnkjstbdvpkikvgfm`)  
**Branch:** `qa/staging-recovery`  
**Production impact:** none; production was not accessed or changed.  
**Deployment:** none.

## Applied staging migrations

1. `20261226180000_staging_officer_identity_lifecycle_hardening`
2. `20261226180100_staging_officer_identity_reason_code_constraints`
3. `20261226180200_staging_officer_identity_lifecycle_invariants`

These migrations were applied with the Supabase migration mechanism to the isolated staging project only.

## Implemented controls

- New identity-link requests receive an `expires_at` value 72 hours after creation.
- Activation locks the pending identity row and refuses approval after expiry. On an expired activation attempt, the identity is transitioned to `expired`, an immutable audit event is written, and the RPC returns false.
- Activation requires a distinct active provisioner from the original requester and revalidates that the original requester remains active and not read-only.
- Target officer personnel status and target profile read-only state are rechecked at activation.
- Pending requests can be cancelled by a different active provisioner; cancellation is timestamped and audited.
- Single-provisioner status change now supports emergency suspension only. It no longer supports direct permanent revocation.
- Permanent revocation uses a separate request/approval record. A different active provisioner must approve; requestor eligibility is revalidated at approval.
- Reason codes are constrained to: `new_officer_account`, `identity_correction`, `account_replacement`, `security_review`, `personnel_status_change`, `administrative_error`, `other_approved`.
- Explanatory notes are limited to 500 characters. Database constraints require a nonblank note when `other_approved` is used.
- Private action-request table has RLS enabled and no grants to anon, authenticated, or service_role.
- Legacy RPC signatures have execute privileges revoked. New signatures are executable by authenticated callers only; each function remains SECURITY DEFINER with an empty search_path.

## Expiry behaviour limitation

Expiry is enforced synchronously when activation is attempted. There is no scheduled background sweeper in this phase, so an expired request may continue to display a pending status internally until an activation attempt materializes its `expired` status and audit event. It cannot be successfully activated after `expires_at`. A scheduled expiry worker is deferred until an approved scheduling mechanism is available.

## Verification performed

Catalog inspection confirmed:
- `expires_at`, `cancelled_at`, `reason_note`, and dual-control action request fields exist.
- New RPC signatures are SECURITY DEFINER with `search_path = ''`.
- New RPCs: anon execution false, authenticated execution true, service_role execution false.
- Legacy RPC signatures: authenticated execution false.
- Identity and action-request tables have RLS enabled.
- anon, authenticated, and service_role have no direct table privileges on the private identity tables.
- Constraints enforce lifecycle states, timestamps, controlled reason codes, and note length.
- Current row counts: 0 provisioners, 0 identity events, 0 identity links, 0 revocation action requests.

## Not yet tested

No Auth users, provisioners, or officer records were created. Therefore no behavioural lifecycle tests have been executed. In particular, concurrency, requestor-revocation denial, expired-request transition, cancellation, suspension, revocation dual control, and SECURITY DEFINER behaviour remain unproven until synthetic staging fixtures are approved and created.

## Governance remains open

- Appointing authority and appointment/removal process remain unapproved.
- Provisioner allowlist remains empty.
- The reason-code vocabulary and emergency-suspension policy are engineering defaults pending operational owner sign-off.
- Permanent revocation now requires dual control at the database RPC layer.
- No reactivation/replacement workflow has been implemented.
- Production migration, production accounts, and deployment require separate approvals.
