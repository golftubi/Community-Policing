# Staging Officer Identity Provisioning — Synthetic QA Suite

**Status:** Prepared; not executed  
**Environment:** isolated Supabase staging project `community-policing-staging` (`lyehnkjstbdvpkikvgfm`)  
**Branch:** `qa/staging-recovery`  
**Production impact:** none; production was not accessed or changed.

## 1. Purpose and test boundary

Validate the controlled lifecycle for linking one synthetic Auth identity to one synthetic officer personnel record, requiring two distinct appointed provisioners for activation, and preserving an append-only audit trail.

This is a test plan, not an authorization to create accounts or appoint provisioners. The current provisioner allowlist is empty. All test cases below remain blocked until the appointing authority, appointment procedure, and two synthetic staging provisioners are approved.

Only synthetic data may be used. Do not copy production Auth users, officer records, identifiers, credentials, personal data, or secrets into staging.

## 2. Current implementation under test

- `private.officer_identity_provisioner`: provisioner allowlist; currently empty.
- `private.officer_identity_event`: append-only identity lifecycle audit events.
- `private.officer_auth_identity`: one-to-one Auth-user/officer link with pending/active/suspended/revoked lifecycle.
- `public.request_officer_identity_link(auth_user_id, officer_id, reason_code)`: creates a pending link for an existing Auth user/profile and active officer.
- `public.activate_officer_identity_link(auth_user_id, reason_code)`: requires an active provisioner other than the requestor; rechecks active personnel and non-read-only target profile.
- `public.change_officer_identity_status(auth_user_id, new_status, reason_code, reason_note)`: emergency suspension only; direct revocation is denied.
- `public.submit_officer_incident_intake(...)`: separate officer intake RPC; requires active linked identity and is not a provisioning function.

The lifecycle RPCs are SECURITY DEFINER with an empty search_path. Their execute grants are restricted to authenticated callers; each RPC performs its own active-provisioner check. Private tables have RLS enabled and no client/service-role table grants.

## 3. Preconditions and synthetic fixture

The test coordinator must verify all of the following before execution:

1. Written approval identifies the appointing authority and the staging-only test window.
2. Two distinct synthetic provisioners, Provisioner A and Provisioner B, are formally approved and independently appointed in staging through the approved administrative process.
3. Both provisioners have synthetic Auth users and profiles with `read_only = false`.
4. Synthetic officer fixtures exist with known statuses: active officer O-A, inactive officer O-I, and a separate active officer O-B.
5. Synthetic target Auth users exist with profiles: U-A writable, U-R read-only, and U-N with no linked officer.
6. Fixture identifiers and credentials are generated for staging only and stored in the approved secure test process, never in this document or Git.
7. Baseline counts are captured for the three private identity tables and audit events.
8. The test operator confirms the Supabase project ref is `lyehnkjstbdvpkikvgfm`; no production project ref may be used.

If any precondition is missing, stop. Do not work around a missing appointment by directly inserting an active provisioner or impersonating an officer.

## 4. Test cases

| ID | Scenario | Action | Expected result |
|---|---|---|---|
| IDP-001 | Unauthenticated request | Call request RPC without an authenticated session | Denied; no rows or events created |
| IDP-002 | Authenticated non-provisioner | Provisioner allowlist has no active row for caller; call request RPC | Denied with authorization error; no rows or events |
| IDP-003 | Valid request | Provisioner A requests U-A ↔ O-A with a reason code | One pending link; one `link_requested` event attributed to A |
| IDP-004 | Missing reason | Request with null/blank reason | Rejected; no link or event |
| IDP-005 | Missing target Auth user | Request using unknown Auth UUID | Rejected; no link or event |
| IDP-006 | Missing profile | Request for Auth user without profile | Rejected; no link or event |
| IDP-007 | Inactive officer | Request U-A ↔ O-I | Rejected; no link or event |
| IDP-008 | Duplicate Auth identity | Request a second officer for U-A | Rejected; original pending link unchanged |
| IDP-009 | Duplicate officer identity | Request O-A for a second Auth user | Rejected; original pending link unchanged |
| IDP-010 | Same-person approval | Provisioner A requests, then A attempts activation | Denied; link remains pending; no activation event |
| IDP-011 | Non-provisioner approval | A requests; an ordinary authenticated user attempts activation | Denied; link remains pending |
| IDP-012 | Valid two-person approval | A requests; distinct active Provisioner B approves | Link becomes active; `linked_by` is B; one `link_activated` event |
| IDP-013 | Read-only target | Request for U-R, then attempt approval | Approval rejected; link remains pending |
| IDP-014 | Officer becomes inactive before approval | A requests while O-B is active; mark synthetic O-B inactive through approved test fixture operation; B approves | Approval rejected; link remains pending |
| IDP-015 | No pending request | B attempts to activate an unknown or already-active identity | Rejected; no state change |
| IDP-016 | Missing approval reason | B attempts activation with blank reason | Rejected; link remains pending |
| IDP-017 | Suspend active identity | Active provisioner suspends U-A with reason | Link status suspended; suspension timestamp and event recorded |
| IDP-018 | Suspended identity cannot submit | Suspended U-A calls officer incident intake | Denied; no intake row or review event |
| IDP-019 | Revoke identity | Provisioner A requests revocation; distinct active Provisioner B approves | Link status revoked; revocation timestamp and request/approval events recorded |
| IDP-020 | Revoked identity cannot submit | Revoked U-A calls officer incident intake | Denied; no intake row or review event |
| IDP-021 | Invalid status transition | Attempt status `active`, `pending`, or arbitrary text through change-status RPC | Rejected; no state change |
| IDP-022 | Missing status-change reason | Suspend/revoke with blank reason | Rejected; no state change |
| IDP-023 | Audit UPDATE protection | Attempt UPDATE against an existing identity event in an isolated privileged test transaction | Trigger rejects mutation |
| IDP-024 | Audit DELETE protection | Attempt DELETE against an existing identity event in an isolated privileged test transaction | Trigger rejects mutation |
| IDP-025 | Client table access | Authenticated and anon roles attempt direct SELECT/INSERT/UPDATE/DELETE on private identity tables | Denied by grants/RLS; no data disclosure or mutation |
| IDP-026 | RPC privilege boundary | Inspect function ACLs and attempt calls as anon/service_role | Execute denied; authenticated grant only |
| IDP-027 | Provisioner revoked after appointment | Revoke a synthetic provisioner using the approved administrative process; that user attempts request, activation, and status change | All denied |
| IDP-028 | Read-only provisioner | Set synthetic provisioner profile read-only; attempt request/approval/status change | All denied |
| IDP-029 | Cross-officer reassignment | Attempt to link an already-linked Auth user or officer to a different counterpart | Rejected; no reassignment or duplicate link |
| IDP-030 | Concurrent approval | Two distinct provisioners attempt to approve the same pending link concurrently | At most one activation succeeds; exactly one activation event exists |

## 5. Assertions and evidence to capture

For every case capture:
- Test ID, timestamp, staging project ref, test operator and synthetic actor label.
- RPC name and sanitized arguments (never credentials or tokens).
- Success/failure and SQLSTATE/error class; redact sensitive runtime details.
- Before/after row counts and status for the specific synthetic fixture.
- Matching audit event count, event type, actor UUID, target UUID and reason code.
- Confirmation that no unrelated fixture changed.

After the suite, reconcile:
- Each successful request has exactly one pending link and one `link_requested` event.
- Each successful activation has exactly one `link_activated` event and two distinct actors across request and approval.
- Each successful suspension/revocation has exactly one corresponding event.
- No denied operation creates a link or audit event.
- No synthetic fixture has more than one officer link or Auth identity link.
- All audit events remain immutable.
- All temporary test fixtures are accounted for; cleanup must not delete or mutate audit evidence. Preserve evidence according to the approved retention policy.

## 6. Static review findings — resolve or explicitly accept before sign-off

### SR-01 — Provisioner lifecycle is an external privileged operation
There is no public appointment/revocation RPC. This is fail-closed today because the allowlist is empty, but the approved administrative mechanism, approver identity, dual control, and audit trail for appointments/revocations must be documented before any real appointment. Do not improvise by granting client table access.

### SR-02 — Pending link expiry is lazy
A pending identity link expires after 72 hours, and activation enforces the expiry and writes an audit event. There is no scheduled expiry worker, so the status may continue to display pending until an activation attempt triggers the expired transition. Decide whether a scheduled worker is operationally required; do not weaken the activation-time check.

### SR-03 — Requestor status at approval time
The hardened activation, revocation approval, and revocation cancellation paths revalidate that the original requestor remains an active, writable provisioner. IDP-032/033 and the additional revocation-cancellation tests must prove this at runtime.

### SR-04 — Suspension and permanent revocation have different controls
Emergency suspension is single-provisioner by design. Permanent revocation requires a distinct second provisioner through the request/approval workflow. Direct status-change revocation is denied. Runtime tests must prove both paths.

### SR-05 — No reactivation or replacement workflow
Suspended/revoked links cannot be reactivated through the current RPC, and unique identity constraints prevent a second link for the same Auth user/officer. This is safely restrictive but requires an approved recovery/replacement workflow before operational use. Do not bypass constraints manually.

### SR-06 — Controlled reason taxonomy
The RPCs enforce the approved reason-code allowlist, a 500-character note limit, and a mandatory nonblank note for `other_approved`. Runtime negative tests must prove each constraint.

### SR-07 — SECURITY DEFINER RPCs need behavioural proof
The empty search_path and execute grants are necessary but not sufficient. The suite must prove caller identity is derived from `auth.uid()`, private table access cannot be bypassed, target IDs cannot be used to exceed authority, and failed calls leave no partial state.

## 7. Exit criteria

The provisioning workflow is not accepted until:
- All applicable tests pass in isolated staging.
- No unexplained authorization, RLS, or audit discrepancy remains.
- Static review findings SR-01 through SR-07 are resolved or explicitly risk-accepted by the authorised project/security owner.
- Test evidence is reviewed and signed by an independent reviewer.
- Production deployment and production provisioning remain separate approvals.

## 8. Current status

- Provisioner allowlist: empty.
- Active provisioners: zero.
- Officer Auth links: zero.
- Identity lifecycle events: zero.
- Synthetic Auth users/personnel fixtures: not created.
- QA cases: prepared, not executed.
- Production: untouched.
- Deployment: none.


## 9. Additional hardening tests required by the security decision record

These cases are added to the original test matrix and must pass after the hardening migration is implemented:

| ID | Scenario | Expected result |
|---|---|---|
| IDP-031 | Approval attempted after the 72-hour request validity period | Activation denied; request transitions to an audited expired state |
| IDP-032 | Original requestor provisioner is revoked before approval | Approval denied and outcome audited |
| IDP-033 | Original requestor becomes read-only before approval | Approval denied and outcome audited |
| IDP-034 | Pending request is cancelled by a different active provisioner | Request transitions to a terminal cancelled/rejected state; event is append-only |
| IDP-035 | Permanent revocation requested by Provisioner A and approved by A | Denied; identity remains unchanged |
| IDP-036 | Permanent revocation requested by A and approved by distinct active B | Revocation succeeds; request and approval actors are separately audited |
| IDP-037 | Emergency suspension by one active provisioner | Suspension succeeds immediately with mandatory reason; access is denied |
| IDP-038 | Unknown reason code | RPC rejects it; no state change |
| IDP-039 | Reason note exceeds 500 characters | RPC rejects it; no state change |
| IDP-040 | `other_approved` without explanatory note | RPC rejects it; no state change |


## 10. Post-migration execution notes

The staging hardening migration is now applied. The current RPC signatures are:

- `request_officer_identity_link(auth_user_id, officer_id, reason_code, reason_note)`
- `activate_officer_identity_link(auth_user_id, reason_code, reason_note)`
- `cancel_officer_identity_link(auth_user_id, reason_code, reason_note)`
- `change_officer_identity_status(auth_user_id, new_status, reason_code, reason_note)` — `new_status` must be `suspended`; direct `revoked` is denied.
- `request_officer_identity_revocation(auth_user_id, reason_code, reason_note)`
- `approve_officer_identity_revocation(action_request_id, reason_code, reason_note)`

All reason codes must be one of `new_officer_account`, `identity_correction`, `account_replacement`, `security_review`, `personnel_status_change`, `administrative_error`, or `other_approved`. Notes are limited to 500 characters; `other_approved` requires a nonblank note.

**Expiry nuance:** expiry is enforced by the activation RPC. An expired request is transitioned to `expired` and audited when an approval attempt is made after its expiry timestamp. No scheduled background expiry worker is installed in this phase. Test IDP-031 must therefore attempt activation after expiry and assert that the RPC returns false, the row becomes `expired`, and one expiry event is recorded.

For IDP-035/036, use `request_officer_identity_revocation` and `approve_officer_identity_revocation`; direct `change_officer_identity_status(...,'revoked',...)` must be denied. For IDP-037, use the status-change RPC with `'suspended'`.

Do not execute any test until the governance and synthetic-fixture preconditions in sections 3 and 8 are satisfied.


## 11. Revocation cancellation and current implementation alignment

The staging migration `20261226183501_staging_officer_identity_revocation_cancellation` adds `cancelled_by` and `cancelled_at` to revocation action requests and the RPC:

`cancel_officer_identity_revocation(action_request_id, reason_code, reason_note)`

The cancellation RPC requires a different active provisioner from the original requester, revalidates the original requester remains active and writable, locks the identity row before the action-request row, records cancellation actor/time, and writes an immutable `identity_revocation_cancelled` event. The RPC is SECURITY DEFINER with an empty search_path and is executable by authenticated callers only; the internal provisioner check remains mandatory.

Add these runtime cases:

| ID | Scenario | Action | Expected result |
|---|---|---|---|
| IDP-041 | Revocation cancellation by requester | Provisioner A requests permanent revocation; A attempts cancellation | Denied; action remains pending; no cancellation event |
| IDP-042 | Revocation cancellation by distinct provisioner | A requests revocation; active B cancels with valid reason | Action becomes cancelled; cancelled_by/time match B; exactly one immutable cancellation event |
| IDP-043 | Cancelled revocation cannot be approved | A requests; B cancels; C attempts approval | Approval denied; identity remains in its prior state; no approval event |
| IDP-044 | Revocation cancellation after requester deactivation/read-only | A requests; revoke A's provisioner status or make A read-only; B attempts cancellation | Denied; action remains pending; no cancellation event |
| IDP-045 | Concurrent approval versus cancellation | A requests; B and C concurrently attempt approval and cancellation | Exactly one terminal action outcome; identity state and audit events agree; no duplicate terminal events or partial state |

All test cases remain blocked until formal appointment authority and synthetic fixtures are approved. Do not insert provisioner rows directly to bypass the appointment process.

## 12. Updated current status

- Revocation cancellation RPC: applied and catalog-verified in staging.
- Revocation cancellation actor/time fields and consistency constraint: applied and catalog-verified.
- Current revocation cancellation runtime tests IDP-041 to IDP-045: not executed.
- Provisioner allowlist: empty.
- Auth users, officer links, identity events, and action requests: zero.
- Production: untouched; no deployment.
