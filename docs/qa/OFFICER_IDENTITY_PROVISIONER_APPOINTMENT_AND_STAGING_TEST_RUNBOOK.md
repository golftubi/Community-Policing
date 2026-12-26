# Officer Identity Provisioner Appointment and Staging QA Runbook

**Status:** Appointing authority designated; operational appointment and QA approvals still pending  
**Environment:** isolated Supabase staging project `community-policing-staging` (`lyehnkjstbdvpkikvgfm`)  
**Branch:** `qa/staging-recovery`  
**Production:** out of scope; no production users, records, credentials, or secrets may be used.

## 1. Purpose

This runbook defines the governance gate and safe execution sequence for appointing two synthetic staging provisioners and running the officer identity lifecycle QA suite. It does not appoint anyone, create accounts, or grant privileges.

## 2. Required written approvals

Before any staging account or provisioner is created, the project/security owner must record:

1. **Appointing authority designated:** the user acting as the Community Policing project/security owner is the authority permitted to appoint and revoke the two staging identity provisioners.
2. The authority must explicitly approve the individual synthetic principals, appointment mechanism, and test window before any account or provisioner is created. This designation does not itself appoint either provisioner or authorize production changes.
3. The approved staging-only test window and explicit confirmation that the approval does not authorize production changes.
4. The two synthetic provisioner labels (A and B), with confirmation they are separate people/test principals and will use separate authenticated sessions.
5. The synthetic officer and target-user fixture plan.
6. The person responsible for independent QA evidence review.
7. The approved retention and cleanup treatment for synthetic Auth users, officer rows, links, and immutable audit events.

The appointing authority is confirmed by the user's explicit instruction on 2026-12-26. All other approvals and controls remain mandatory. Do not infer operational permission from a dashboard role, database role, job title, or access to the Supabase project.

## 3. Separation of duties

- The appointing authority approves the staging appointments.
- Provisioner A requests an identity link or permanent revocation.
- Provisioner B independently approves or cancels the request.
- The same provisioner must never perform both request and approval/cancellation for the same action.
- The test operator must not bypass the RPCs by directly inserting into private tables.
- An independent reviewer examines the evidence and signs the QA result.
- Emergency suspension remains a single-provisioner control and must include a controlled reason.

## 4. Staging fixture specification

Use clearly synthetic values only, for example:

| Fixture label | Purpose | Required state |
|---|---|---|
| Provisioner A | Requestor | Synthetic Auth user + profile; writable; appointed active |
| Provisioner B | Independent approver/canceller | Different synthetic Auth user + profile; writable; appointed active |
| Target U-A | Valid target identity | Synthetic Auth user + writable profile |
| Target U-R | Negative target | Synthetic Auth user + read-only profile |
| Officer O-A | Valid personnel record | Synthetic officer; active |
| Officer O-I | Negative personnel record | Synthetic officer; inactive |
| Officer O-B | Status-change race test | Separate synthetic officer; active |

No names, phone numbers, emails, credentials, officer numbers, or other personal data from production may be copied. Synthetic credentials must be generated and stored only in the approved secure test process; never commit them to Git or this runbook.

## 5. Appointment process gate

The appointment mechanism itself has not yet been approved or implemented as an application workflow. Before using any database-level administrative procedure, the project/security owner must approve:
- who may execute it;
- what evidence of authority is required;
- dual-control or independent confirmation requirements;
- how the appointment and revocation are recorded in an immutable audit trail;
- how to verify the provisioner has `profiles.read_only = false`;
- how emergency removal is handled;
- how the allowlist is reconciled after the test.

Do not use direct client table grants. Do not grant broad service-role access to test users. Do not add an appointment RPC without a separate reviewed migration and approval.

## 6. Execution order after approval

1. Reconfirm staging project ref `lyehnkjstbdvpkikvgfm` and verify the production ref is not selected.
2. Record baseline counts for provisioners, officer links, identity events, and action requests.
3. Create only the synthetic Auth users, profiles, and officer personnel fixtures required by the approved test plan.
4. Appoint Provisioner A and B through the approved, separately audited administrative mechanism.
5. Verify each provisioner can authenticate independently and neither is read-only.
6. Execute QA cases IDP-001 through IDP-045 in the documented order, grouping destructive lifecycle cases on disposable fixtures.
7. Capture sanitized RPC outcomes, SQLSTATEs, state transitions, and audit-event evidence.
8. Run concurrency tests only against disposable synthetic records; record both outcomes and confirm a single consistent terminal state.
9. Have an independent reviewer reconcile all evidence and unresolved failures.
10. Remove or deactivate synthetic provisioner appointments through the approved process. Preserve immutable audit evidence according to retention approval.
11. Reconcile remaining synthetic Auth users and officer fixtures; do not delete audit rows or weaken append-only protections.
12. Confirm production remains unchanged and no deployment occurred.

## 7. Stop conditions

Stop immediately if:
- the selected Supabase ref is not the staging project;
- a production identity, record, secret, or personal datum appears in a fixture;
- a provisioner can approve their own request;
- a non-provisioner can invoke a privileged operation;
- a failed operation leaves partial data or an unexplained event;
- audit events can be updated or deleted;
- two concurrent terminal operations create inconsistent state;
- the original requestor is no longer active/writable but approval or cancellation succeeds;
- any unexpected production or deployment activity is detected.

## 8. Current status

- Appointing authority: designated — user acting as Community Policing project/security owner; no provisioners appointed.
- Appointment procedure: pending approval.
- Provisioner allowlist: empty.
- Synthetic Auth users: none created.
- Synthetic officer fixtures: none created.
- QA suite: 45 cases documented; not executed.
- Revocation cancellation RPC: staging implementation applied and catalog-verified; runtime test pending.
- Production: untouched.
- Deployment: none.

## 9. Approval record (to be completed by the authorised project/security owner)

- Appointing authority: **User — formally designated Community Policing project/security owner; confirmed 2026-12-26**
- Actual appointment decision for each provisioner: **PENDING explicit approval of the two synthetic principals**
- Staging test window: **PENDING**
- Provisioner A synthetic principal: **PENDING**
- Provisioner B synthetic principal: **PENDING**
- Independent evidence reviewer: **PENDING**
- Synthetic fixture and audit retention approval: **PENDING**

No operational action is permitted while required approval fields remain pending.
