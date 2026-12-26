# Officer Identity, Dashboard and Least-Privilege Access Design

**Status:** Design proposal; not an implementation or security sign-off  
**Branch:** `qa/staging-recovery`  
**Environment:** Documentation only; no database or production changes

## 1. Confirmed requirement

Every officer will have an individual application login account. Officers will receive different dashboards and permissions according to their assigned operational role. Field officers are the lowest-privilege officer tier.

An officer account is an individual identity, not a shared station or team login. The account must be linked to one verified personnel record. Authentication proves identity; it does not by itself confer operational authority.

## 2. Fit with the approved hierarchy

Officer accounts sit below the State, Division and Command authority tiers already defined. They do not become another form of administrator.

- State Overwatch remains the only globally unrestricted account.
- State, Divisional and Command department/Overwatch permissions remain limited by their approved department and geography.
- An officer account cannot acquire administrative authority from `profiles.role='admin'`, `police_role`, `access_scope`, a dashboard choice, or a client-supplied identifier.
- The officer's operational designation, department, station, division and command must be validated against trusted personnel and organizational records.
- The reserved `officer` authority level must not be activated until the permission matrix and provisioning flow are implemented and tested.

## 3. Identity and provisioning rules

1. One officer personnel record may be linked to one active Auth user account; prevent duplicate links.
2. The account must be provisioned by an authorized administrator through a trusted server-side workflow. No public self-registration or client-side privilege assignment.
3. The provisioning workflow must verify the officer record and the administrator's authority over the relevant geography.
4. The officer must not be able to change their own rank, designation, department, station, command, division, authority level, read-only status, or linked personnel ID.
5. Deactivation, suspension, transfer and reassignment must revoke or recalculate access promptly. A transfer must not leave access to the former command or division.
6. All provisioning, role changes, transfers, suspensions and deactivations must create immutable, scope-aware audit events.
7. Password reset and account recovery must not alter operational authority.

## 4. Proposed officer access tiers

These are capability profiles, not new confirmed ranks. Exact supervisory titles and powers remain subject to approval.

| Tier | Proposed purpose | Default privilege |
|---|---|---|
| Field Officer | Patrol and assigned field duties | Lowest; assigned-task access only |
| Designated/Specialist Officer | Approved specialist duties | Only explicitly granted specialist capabilities |
| Supervisory Officer | Supervision of a defined team or station | Only explicitly delegated team/station scope |

Do not infer that a rank automatically grants access to Intelligence, informants, cases, surveillance, evidence repositories or administration. A designation is not a permission unless a server-side policy maps it to an approved capability.

## 5. Field Officer — minimum default permission baseline

### May be considered for access, subject to final operational approval

- View a minimal version of their own personnel/profile details.
- View their own current duty, patrol assignment, shift and task instructions.
- View only incidents/tasks explicitly assigned to them or their active team, with only the fields required to perform the assignment.
- Submit a field report or incident update against an assigned task.
- View their own notifications and mark those notifications as read.
- View limited station/command reference information needed to identify their assigned duty location.
- View only the vehicle/equipment assignment explicitly allocated to them, if that workflow is approved.

### Deny by default

- Other officers' personnel files, credentials or private profile data.
- Unassigned incidents, cases, evidence, case notes or occurrence-book records.
- Intelligence files, informant identities, watchlists, suspect dossiers, surveillance records, plate scans, drone missions or body-camera repositories.
- Audit logs, push configuration, delivery logs, authority registry and administrative settings.
- User/account creation, profile administration, role assignment, access-scope changes or organizational restructuring.
- Cross-command, cross-division or state-wide searches.
- Bulk export, unrestricted downloads, deletion or alteration of evidentiary/audit records.
- Any action requiring a capability not explicitly granted.

A field officer's ability to create a report does not imply permission to read every report or to change the parent incident's ownership, geography, department or assignment.

## 6. Dashboard contract

The dashboard is a presentation of server-authorized capabilities, not an authorization boundary.

- Build dashboard navigation from a server-returned capability set for the authenticated user.
- Each page, query, mutation, RPC and realtime subscription must independently enforce authorization in the database or trusted server.
- A hidden menu, disabled button, route guard or client-side role check is never sufficient.
- Direct URL access and direct Supabase API/RPC calls must be tested.
- The dashboard must clearly identify the officer's active assignment and organizational context without exposing unrelated records.
- If the account is suspended, unlinked, read-only, missing a valid scope, or has a stale assignment, fail closed and show an access/support state rather than broadening access.

## 7. Data authorization rules

- Resolve the authenticated user to exactly one active officer profile/personnel record through a protected relationship.
- Derive the officer's current command/division from trusted, validated records; do not trust names, LGA text, station labels or values sent by the browser.
- Use explicit assignment relationships for incident, patrol, vehicle and task access. Do not equate being in the same command with being assigned to every record.
- Enforce row-level security for reads and writes, plus column-level restrictions or trusted RPCs for sensitive updates.
- Bind report authorship to `auth.uid()`; never accept a browser-supplied author identity as authoritative.
- Validate that a submitted report's parent record is assigned to the officer and that the officer may perform that specific action.
- Preserve evidence and occurrence-book integrity. Officers must not rewrite hashes, author identity, timestamps, historical scope or other immutable fields.
- Read-only and suspended states must be enforced server-side.
- Realtime events must be filtered by the same authorization rules as ordinary reads.

## 8. Proposed frontend changes

The recovered `Admin.jsx` currently edits profile authority-related fields directly from the client. That pattern must be replaced by a trusted provisioning/administration RPC before officer accounts are enabled.

The existing frontend uses broad module-level queries in several operational screens. Before connecting it to the new hierarchy, each officer-facing screen must be redesigned to query only the officer's authorized assignments and records. Do not simply reuse administrator dashboards with fewer menu items.

No frontend code is changed by this design document.

## 9. Required tests before enabling officer accounts

1. Officer A cannot read Officer B's profile, credentials, notifications or assignments.
2. Field Officer A cannot read unassigned incidents, cases, evidence, occurrence-book entries or patrol assignments, including records in the same command.
3. Field Officer A cannot access another command or division.
4. Direct URL navigation does not bypass the dashboard restrictions.
5. Direct table/API/RPC calls cannot bypass restrictions.
6. A field officer cannot promote themselves, alter their scope, change their personnel link or provision another account.
7. A field officer cannot assign themselves to an incident, vehicle, case or team.
8. A report cannot be submitted against an unassigned or out-of-scope parent record.
9. Read-only, suspended, deactivated, unlinked and transferred accounts fail closed.
10. A former command's records become inaccessible after a validated transfer, except for explicitly approved immutable historical access.
11. Realtime subscriptions disclose no unauthorized records.
12. State/Division/Command Overwatch and department-head users retain only their separately approved hierarchical access.
13. Every allowed and denied sensitive operation is audit-tested.
14. No officer can access the State Overwatch registry or alter its singleton assignment.

## 10. Decisions still required before implementation

- Confirm that “field officers having the least” means the least privilege and access of all officer account tiers. This document adopts that interpretation provisionally.
- Confirm the exact officer tiers/designations above Field Officer, if any, and which ranks map to them.
- Decide whether officers can create occurrence-book entries, upload evidence, submit incident reports, update incident status, or only submit field reports for supervisor review.
- Decide whether access is limited to individually assigned tasks or also includes tasks assigned to an officer's active team.
- Define the supervisor's team/station boundaries and delegation/reassignment powers.
- Decide whether officers can see limited colleague identity/contact details while on a shared duty.
- Define account invitation, first-login, password reset, suspension and transfer procedures.

Until these decisions are approved, keep officer authority disabled, create no officer Auth accounts, and grant no officer-level RLS policies.

## 11. Implementation sequence

1. Approve the officer capability matrix and unresolved operational decisions.
2. Add a protected officer-to-auth identity relationship and server-side provisioning workflow.
3. Implement database authorization helpers and policies for explicit assignments.
4. Replace direct profile updates in `Admin.jsx` with trusted RPCs.
5. Implement role/capability-based dashboards and assignment-scoped queries.
6. Create synthetic officer accounts in isolated staging only.
7. Run the negative and positive API, RLS, realtime and UI tests above.
8. Produce a staging sign-off and a separate, reviewed production promotion package. No production changes are implied by staging approval.
