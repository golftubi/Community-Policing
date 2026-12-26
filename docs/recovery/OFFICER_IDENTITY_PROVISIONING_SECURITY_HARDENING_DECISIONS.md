# Officer Identity Provisioning — Security Review Decisions and Hardening Plan

**Status:** Staging design decision record; no operational authority appointment implied  
**Environment:** Community Policing staging only  
**Branch:** `qa/staging-recovery`  
**Production impact:** none

## 1. Purpose

Resolve the security review questions raised by the synthetic officer identity-provisioning QA suite before any synthetic accounts or provisioners are created.

This record adopts conservative engineering defaults for the staging design. It does not appoint an operational authority, approve production provisioning, or authorize creation of real officer accounts.

## 2. Recommended lifecycle policy

| Control | Recommended rule | Rationale |
|---|---|---|
| Pending request lifetime | 72 hours from request creation | Limits stale identity-link requests |
| Requestor eligibility at approval | Requestor must still be an active provisioner and not read-only when approval occurs | Prevents a request surviving loss of authority |
| Activation approval | Two distinct active provisioners; requester cannot approve own request | Separation of duties |
| Emergency suspension | One active provisioner may suspend immediately with a mandatory reason | Rapid containment of compromised or inappropriate access |
| Permanent revocation | Two-person approval, distinct from requester; emergency suspension remains available immediately | Makes irreversible access removal auditable and controlled |
| Rejection/cancellation | A distinct active provisioner may reject/cancel a pending request; record actor, reason and timestamp | Avoids stale pending links without deleting evidence |
| Reactivation | No direct reactivation of suspended/revoked identities; require a fresh reviewed link request after a documented identity-recovery decision | Avoids silent restoration of access |
| Replacement | A controlled replacement workflow must preserve the old link's immutable audit history and enforce one active identity per officer | Prevents account swapping and orphaned identities |
| Reason codes | Controlled vocabulary, with a bounded optional explanatory note | Enables consistent audit and reporting |
| Provisioner appointment | No client-facing appointment RPC; appointing authority, dual-control mechanism, review cadence and removal procedure must be approved before any appointment | Avoids self-appointment or privilege escalation |

## 3. Controlled reason-code vocabulary proposal

Use the following machine-readable codes for identity lifecycle actions:

- `new_officer_account`
- `identity_correction`
- `account_replacement`
- `security_review`
- `personnel_status_change`
- `administrative_error`
- `other_approved`

A reason code must be selected from the allowlist. For `other_approved`, require a concise explanatory note. Enforce a maximum note length of 500 characters and reject whitespace-only values. Do not store passwords, access tokens, personal secrets or unnecessary sensitive information in reason notes.

This vocabulary is a proposed staging baseline and requires operational owner approval before production use.

## 4. Required technical changes before synthetic lifecycle execution

1. Add an explicit pending-request expiry timestamp and enforce it in the database activation path. Expiry must produce a durable audit event and a terminal/cancellable request state; it must not silently delete the request.
2. At approval time, verify both the approving provisioner and the original requesting provisioner remain active and writable. If the requestor has been revoked or made read-only, reject the approval and record the outcome.
3. Add explicit pending-request rejection/cancellation with actor, reason and append-only event.
4. Separate emergency suspension from permanent revocation. Suspension may be one-provisioner immediate action; permanent revocation must have a two-person request/approval path.
5. Add a controlled recovery/replacement procedure. Do not bypass the unique Auth-user/officer constraints with manual edits.
6. Enforce the reason-code allowlist and note length inside the database RPCs, not only in the UI.
7. Define an audited, dual-control administrative process for appointing and revoking staging provisioners. The allowlist must remain empty until this is approved.
8. Ensure all failure paths are transactionally safe and do not leave partial state or misleading audit events.

## 5. Important implementation note

The current implementation does not yet enforce the 72-hour expiry, requestor revalidation, controlled reason vocabulary, pending cancellation, or two-person permanent revocation. These are requirements for the next migration, not claims about existing behaviour.

The current status-change RPC allows a single active provisioner to suspend or revoke a link. This must be changed before lifecycle QA so that permanent revocation follows the two-person rule above.

## 6. Verification gates

Before synthetic QA:
- Migration is applied only to `lyehnkjstbdvpkikvgfm`.
- Catalog confirms the new columns, constraints, RPC definitions, search_path settings and grants.
- Provisioner allowlist remains empty until formal staging appointment approval.
- No Auth users or officer records are created until two synthetic provisioners are approved.
- QA cases cover request expiry, requestor revocation before approval, cancellation, immediate suspension, two-person revocation, reason-code rejection, concurrency and audit immutability.

Before production consideration:
- Operational owner signs off on the reason-code vocabulary, 72-hour validity, emergency suspension authority, revocation dual-control, appointment/removal governance and recovery process.
- Separate production security review, test evidence and deployment authorization are completed.

## 7. Current state

- This record documents the recommended policy; it does not change database behaviour.
- No provisioners appointed.
- No synthetic Auth users or officer records created.
- No identity links or lifecycle events created.
- Production remains untouched; no deployment performed.
