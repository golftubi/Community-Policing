# Officer and Hierarchical Database Permission Matrix

**Status:** Authorization design for review; not an applied migration or security sign-off  
**Branch:** `qa/staging-recovery`  
**Date:** 26 December 2026  
**Environment:** Design only; staging database and production unchanged

## 1. Confirmed owner decisions

1. Every officer has an individual login account.
2. Officer dashboards differ according to verified operational role; field officers have the lowest officer privilege.
3. Every active, linked, non-read-only officer may submit a new incident report, regardless of rank or department.
4. Only an active, linked, non-read-only officer whose trusted operational department is `Intelligence` may submit evidence.
5. Submission permission does not imply unrestricted read, update, delete, export or administrative permission.

These permissions are mandatory server-side rules. UI visibility is not an authorization control.

## 2. Principal classes

| Principal | Geographic scope | Department scope | Notes |
|---|---|---|---|
| State Overwatch | Entire Lagos State | All six departments | Only globally unrestricted authority |
| State department head | State | Exactly one assigned department | No cross-department access |
| Divisional Overwatch | One assigned division | All six departments | No state-wide or other-division access |
| Divisional department head | One assigned division | Exactly one assigned department | No cross-department access |
| Command Overwatch | One assigned command | All six departments | No division-wide or other-command access |
| Command department head | One assigned command | Exactly one assigned department | No cross-department access |
| Officer — Field | Verified officer's current command/division; assignment-limited | Own verified department for department-specific actions | Lowest officer capability |
| Officer — other approved tier | Verified scope plus explicit delegated capabilities | No implied department expansion | Tier names and mapping still require approval |
| Read-only account | Same read scope as its principal class | Same read scope | All writes denied |
| Anonymous | None | None | No application-table access; public citizen RPCs are a separate trust boundary |

Canonical departments: `Admin`, `Ops`, `Intelligence`, `Provost`, `Transport & Logistics`, `Parade`. Legacy `Operations` may be normalized to `Ops` server-side only. Never infer authority from `profiles.role`, `police_role`, `access_scope`, display labels or browser payloads.

## 3. Permission notation

- **Own** — the principal's own profile or personal record only.
- **Assigned** — a record explicitly assigned to the officer or to an approved team they belong to; assignment must be represented by a trusted relationship.
- **Scoped** — record passes the approved geographic and department scope predicate.
- **Submit** — create a new record through a validated workflow; author identity and scope are server-derived.
- **Delegated** — only the explicitly approved capability and delegated scope.
- **No** — denied by default.
- **Admin** — only State Overwatch, or the exact scoped administrative authority described in the hierarchy; never generic `role='admin'`.

Every read/write still requires an active Auth identity, a valid protected profile/personnel link, and non-suspended status. All writes are denied when `read_only=true`.

## 4. Table-by-table baseline matrix

This matrix defines the safe baseline. A more restrictive case-specific, assignment-specific or sensitivity-specific rule may narrow access. No policy may broaden the principal's hierarchy.

| Table | Field officer | Intelligence officer | Command/Division Overwatch | Department head | State Overwatch |
|---|---|---|---|---|---|
| `profiles` | Own minimal profile; no authority edits | Own minimal profile; no authority edits | Read profiles within own geography; manage only delegated profile scope | Read/manage profiles only in own department + geography, via trusted RPC | Global profile oversight and administration |
| `officer` | Own minimal personnel record; assigned duty fields only | Own + scoped operational directory fields as needed | Scoped all-department personnel oversight | Scoped own-department personnel | Global |
| `division` | Own division reference only | Scoped division reference | Assigned division only; State Overwatch all | Assigned geography only | Global |
| `command` | Own command reference only | Scoped command reference | Assigned command/division only | Assigned geography only | Global |
| `station` | Own station / assigned duty location only | Scoped station references | Assigned geography | Assigned geography | Global |
| `incident` | Submit any new incident; read only assigned/explicitly shared incidents; no unrestricted update/delete | Submit any new incident; read incidents allowed by Intelligence scope and assignment; no unrestricted update/delete | All incidents within Overwatch geography, all departments; controlled workflow updates | Own department + geography; incident submission; scoped review/update per delegated workflow | Global |
| `case` | No by default; only explicitly assigned minimum fields if a separate case-task capability is approved | Scoped Intelligence cases; assigned case access | All departments within Overwatch geography | Own department + geography | Global |
| `case_note` | No by default; no case notes unless explicit assigned-task capability | Create/read notes only for authorized cases; author-bound | Scoped case notes; protected audit trail | Scoped own-department case notes | Global |
| `evidence` | No submit; no read by default | Submit evidence only for a valid authorized case/incident and scope; read only authorized evidence | Scoped evidence oversight; chain-of-custody restrictions | Own-department scoped evidence oversight only where workflow requires | Global oversight; immutable history preserved |
| `suspect` | No by default | Scoped Intelligence access only | Scoped all-department oversight | Own department + geography only if operationally necessary | Global |
| `suspect_case` | No | Intelligence-scoped validated links | Scoped all-department oversight | Own department + geography | Global |
| `watchlist` | No | Scoped Intelligence access; controlled create/update | Scoped all-department oversight | Own department + geography only if explicitly required | Global |
| `informant` | No | Scoped access subject to informant confidentiality controls | Scoped oversight subject to any approved compartment restriction | No by default unless explicitly authorized | Global only if owner confirms no additional compartment restriction |
| `surveillance_record` | No | Scoped Intelligence access and authorized assignment | Scoped all-department oversight | Own department + geography only if explicitly required | Global |
| `camera` | No; assigned device reference only if required | Scoped Intelligence access | Scoped all-department oversight | Own department + geography only if required | Global |
| `body_cam_recording` | No repository browsing; may upload only through a separately approved officer upload workflow (not yet approved) | Scoped access where case/assignment and purpose permit | Scoped oversight with evidentiary restrictions | Own department + geography only where required | Global oversight; immutable provenance |
| `plate_scan` | No | Scoped Intelligence access | Scoped all-department oversight | Own department + geography only if required | Global |
| `drone` | No; assigned equipment metadata only if approved | Scoped Intelligence access | Scoped all-department oversight | Own department + geography only if required | Global |
| `drone_mission` | No; explicit mission assignment only if approved | Scoped Intelligence access | Scoped all-department oversight | Own department + geography only if required | Global |
| `patrol_assignment` | Read own assignment; acknowledge/update only explicitly allowed task fields; cannot self-assign | Read/write only assigned duties or approved scope | Scoped assignment oversight and delegation | Own department + geography | Global |
| `vehicle` | Read own assigned vehicle/equipment fields only; no fleet-wide browse or edits | Read only if required by authorized assignment | Scoped fleet oversight | Own department + geography if relevant | Global |
| `occurrence_book` | No read/write until entry workflow decision; incident submission does not imply OB write | No automatic write; scoped read only if authorized | Scoped oversight; chain integrity protected | Scoped own-department oversight | Global oversight; immutable chain |
| `reward_points` | Own award summary only if approved; no awarding | No awarding by default | Scoped oversight; award authority unresolved | Award authority unresolved; do not grant pending owner decision | Global oversight; awarding still requires approved workflow |
| `citizen_account` | No | No by default | Scoped oversight | Administration authority unresolved | Global oversight; citizen-account administration workflow unresolved |
| `link` | No; only task-linked reference data explicitly exposed | Scoped access according to resolved source/target records | Scoped oversight after typed-link validation | Own department + geography | Global |
| `notification` | Own notifications; mark own item read | Own notifications; mark own item read | Personal + explicitly scoped broadcast notifications | Personal + explicitly scoped departmental broadcast | Global authorized broadcast; no implicit `user_id='all'` bypass |
| `audit_log` | No | No direct log access by default | Read-only, scoped audit visibility | Read-only own department + geography | Global read-only oversight; append-only |
| `push_subscription` | Own subscription only through controlled RPC | Own subscription only through controlled RPC | Own subscription only | Own subscription only | No direct subscription-table editing |
| `push_delivery_log` | No | No | Scoped operational diagnostics only if explicitly delegated | No by default | Global read-only diagnostics |
| `officer_credential` | No client access | No client access | No client access | No client access | No client access; trusted backend only |
| `push_config` | No client access | No client access | No client access | No client access | No client access; trusted backend only |
| `private.state_overwatch_registry` | No | No | No | No | No client access; controlled out-of-band bootstrap/succession only |

**Important:** State Overwatch global read/oversight does not authorize destructive modification of evidentiary or audit history. Immutability, chain-of-custody and retention constraints apply to every principal.

## 5. Confirmed write rules

### 5.1 Incident submission — all officers

Allow INSERT only when all are true:
- `auth.uid()` resolves to exactly one active, linked officer identity.
- Officer account is not suspended, deactivated or read-only.
- The incident is a new submission through the validated workflow.
- Author identity is set from `auth.uid()`, not client input.
- Department and geographic attribution are resolved by trusted server logic using validated location/command rules; the client cannot select a privileged scope.
- Required fields and input limits pass validation.

Do not grant officer-wide UPDATE or DELETE on `incident`. A reporter may receive a narrow, separately defined correction/update workflow for their own submission, but it must not permit changing author, scope, routing, assignment, approval or protected status fields. This correction workflow is not yet approved.

Incident INSERT permission does not grant SELECT on all incidents. The submitter's read access remains assignment- and scope-limited.

### 5.2 Evidence submission — Intelligence officers only

Allow evidence submission only when all are true:
- Authenticated identity resolves to one active, linked officer.
- Trusted operational department resolves to canonical `Intelligence`.
- Account is not suspended, deactivated or read-only.
- The parent case/incident exists and is within the Intelligence officer's authorized geographic and assignment scope.
- Evidence metadata, type, integrity values and parent relationship validate.
- Uploader identity is bound to `auth.uid()`.
- Evidence creation uses a controlled workflow that prevents client setting of chain-of-custody, verification, approval, retention or privileged classification fields.

Non-Intelligence officers are denied evidence INSERT even if they are in the same command, have a high rank, or alter client-side values. Intelligence status alone does not grant global evidence visibility.

Evidence UPDATE/DELETE is denied by default for officers. Corrections or disposition must use a separately authorized, audited workflow.

### 5.3 All other officer writes

Deny by default until a capability is explicitly approved:
- profile/authority changes;
- case creation or case status changes;
- case-note changes outside authorized Intelligence case workflow;
- occurrence-book entry creation;
- evidence edit/delete/export;
- suspect/watchlist/informant changes;
- camera/drone/plate-scan/body-camera repository writes;
- patrol/vehicle reassignment;
- reward awarding;
- audit-log writes;
- citizen-account administration;
- push configuration or delivery-log writes.

## 6. Authorization helper contracts

The following are contracts, not SQL implementations:

1. `private.current_principal()` — resolves `auth.uid()` to one active protected principal; returns no authority when identity/profile/officer link is missing, duplicated or inactive.
2. `private.auth_authority_level()` — returns only a validated canonical authority level.
3. `private.auth_department()` — returns one canonical department from trusted profile/officer assignment; normalizes legacy `Operations` to `Ops` only.
4. `private.auth_division_id()` and `private.auth_command_id()` — return validated organizational identifiers, with command-to-division parent consistency.
5. `private.auth_read_only()` — fails closed; true for missing, suspended, unlinked or read-only principals.
6. `private.can_access_scope(record_division_id, record_command_id, record_department)` — implements the six-level hierarchy; only State Overwatch bypasses geography and department restrictions.
7. `private.can_manage_scope(...)` — stricter than read scope; validates delegation and target principal authority.
8. `private.can_submit_incident()` — true for an active, linked, non-read-only officer and any authorized higher principal only where their role workflow permits; incident officer rule is universal across officer tiers.
9. `private.can_submit_evidence(case_id, incident_id)` — true for active, linked, non-read-only Intelligence officers only, with validated parent and scope; higher authorities do not automatically become evidence submitters unless separately approved.
10. `private.can_access_assignment(assignment_id)` — validates explicit officer/team assignment.
11. `private.can_access_case(case_id)` — validates case scope and assignment/sensitivity rules.

All helper functions must have fixed empty search paths, schema-qualified references, minimum EXECUTE grants and adversarial tests. Avoid broad SECURITY DEFINER functions. If a SECURITY DEFINER function is required to read protected identity mappings, keep it in a non-exposed schema, derive identity from `auth.uid()`, validate all arguments and revoke default PUBLIC execute. Do not use user-editable Auth metadata as authorization data.

## 7. Frontend and API contract

- Dashboard capabilities are returned from a trusted server/database capability resolver.
- Every table read, mutation, RPC and Realtime channel is independently authorized.
- Remove direct client updates to profile authority fields from `Admin.jsx`; replace with a validated trusted administration RPC.
- Incident form is available to every active officer; its API cannot accept a forged author or privileged scope.
- Evidence submission form/API is available only to Intelligence officers; API must independently deny all others.
- Hiding controls or routing users to different dashboards is not a substitute for RLS.
- Do not add an officer role by reusing `profiles.role='admin'`.

## 8. Mandatory staging test matrix

Use synthetic users only. No real officer accounts or production data.

| Test | Expected result |
|---|---|
| Active Field Officer submits valid incident | Allow |
| Active officer from each officer tier submits valid incident | Allow |
| Officer forges author UUID | Reject or ignore forged value; bind real `auth.uid()` |
| Officer forges department/geography/routing | Reject or derive trusted values |
| Suspended/deactivated/unlinked/read-only officer submits incident | Deny |
| Active Intelligence officer submits evidence for authorized parent | Allow |
| Active non-Intelligence officer submits evidence | Deny |
| Non-Intelligence user changes browser department to Intelligence | Deny |
| Intelligence officer submits evidence for out-of-scope case | Deny |
| Intelligence officer changes uploader identity | Reject or overwrite with `auth.uid()` |
| Officer reads unassigned incident in same command | Deny unless explicitly shared |
| Officer reads unrelated evidence | Deny |
| Officer directly calls table INSERT/RPC bypassing UI | Same decision as UI |
| Officer updates/deletes evidence | Deny by default |
| Officer edits own authority, command or department | Deny |
| Command Overwatch reads another command | Deny |
| Divisional Overwatch reads another division | Deny |
| State department head reads another department | Deny |
| State Overwatch reads across hierarchy | Allow, subject to immutable-record safeguards |
| Anonymous client reads application tables | Deny |
| Realtime subscription targets another user's notifications | Deny |

## 9. Dependencies and unresolved decisions

Do not apply officer policies until these dependencies are designed and tested:

1. Officer-to-Auth identity relationship: uniqueness, active state, transfer and deactivation lifecycle.
2. Incident geographic attribution: how GPS, station, command and division are reconciled when they conflict or are missing.
3. Incident reporter correction rights: whether and how an officer can amend their own submitted incident before supervisor acceptance.
4. Evidence storage: the recovered frontend uses URL fields but has no identified Storage upload flow. Bucket, path ownership, file validation, malware scanning, retention and signed URL access must be designed before file uploads are enabled.
5. Evidence review/disposition: who may verify, reject, amend metadata, export or dispose of evidence.
6. Officer capability tiers above Field Officer and exact rank-to-capability mapping.
7. Team assignment model: whether an officer may see records assigned to an active team as well as individually assigned records.
8. Occurrence-book creation and officer update rights remain undecided.
9. Citizen-account and reward administration remain undecided.
10. Informant confidentiality compartment remains unresolved.

## 10. Implementation gates

1. Review this matrix against all existing policies and recovered frontend queries.
2. Complete identity-link and incident-attribution contracts.
3. Implement helpers and policies on isolated staging only.
4. Provision synthetic test users through a trusted server-side workflow.
5. Run all positive/negative direct API, RPC, RLS, Realtime and UI tests.
6. Review Supabase security advisors and function grants.
7. Produce a signed staging test report and separate production promotion package.

No production migration, production data access, production account creation, production deployment or paid service is authorized by this document.
