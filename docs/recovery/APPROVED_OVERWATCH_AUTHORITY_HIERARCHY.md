# Approved Overwatch Authority Hierarchy

Status: Approved hierarchy recorded for staging remediation
Scope: Community Policing Ops Console
Target branch: qa/staging-recovery
Production impact: None

## 1. Governing model

The authority model has three geographic tiers. Departmental authority is nested within each geographic tier; departments are not a separate geographic tier.

1. State Overwatch — overall Lagos State authority.
2. State Departments — statewide authority limited to the officer's assigned department.
3. Divisional Overwatch — overall authority within one assigned Division.
4. Divisional Departments — authority limited to the officer's assigned department within one assigned Division.
5. Command Overwatch — overall authority within one assigned LGA or LCDA Command.
6. Command Departments — authority limited to the officer's assigned department within one assigned Command.

Field officers remain a distinct restricted operational access class, not an additional Overwatch tier. Their permissions must be explicitly limited to their assigned Command, department and permitted field workflows.

## 2. Canonical scope representation

Use the existing profile dimensions as the initial conceptual mapping, subject to schema remediation and tests:

- org_level: State | Division | Command
- access_scope: full | department | officer
- department: canonical department identifier/value for department-scoped users
- division_id: required for Division and Command users; null for State users
- command_id: required for Command users; null for State and Division users

Interpretation:
- State + full = State Overwatch.
- State + department = State Department.
- Division + full = Divisional Overwatch.
- Division + department = Divisional Department.
- Command + full = Command Overwatch.
- Command + department = Command Department.
- officer = field-officer restrictions, irrespective of the wider management tiers.

Do not let rank, job title, or promotion independently grant application permissions. Authorization is based on validated profile scope and explicit permissions.

## 3. Command hierarchy

Command is the sole operational geographic entity below Division. There must not be a separate Station entity in the target model.

- LGA Commands and LCDA Commands are separate selectable Commands.
- Each LCDA Command has one parent LGA Command.
- Each Command belongs to one Division.
- The LCDA's Division must match its parent LGA Command's Division.
- An LGA Command's Overwatch scope includes its own LGA and its child LCDA Commands unless a future explicit policy decision narrows that inheritance.
- An LCDA Command's Overwatch scope is restricted to that LCDA.
- Division scope includes all LGA and LCDA Commands belonging to that Division.
- State scope includes all five Divisions and their Commands.

No Station table or Station ID should be used as a parallel authorization scope. Physical police facilities, if later needed for operational records, must be represented as facility/location metadata attached to a Command and must not become an authority tier.

## 4. Department isolation

The department registry must be canonical and centrally controlled. Existing application role labels indicate Admin, Intelligence, Operations and Provost as candidate department names; reconcile these with the approved organisational chart before seeding the registry.

A department-scoped user may access only records:
- within the user's geographic scope; and
- belonging to the user's own department, where the record has departmental classification.

A full-scope Overwatch user may access all departments only within their assigned geographic scope. State Overwatch is the only ordinary operational scope that spans the entire State.

Unclassified or null-department records must not be implicitly exposed to department-scoped users. Define explicit handling for unclassified records before enabling production policies.

## 5. Mandatory authorization invariants

1. Enforce geographic and department scope in PostgreSQL RLS and trusted server-side functions.
2. Enforce both USING and WITH CHECK for UPDATE policies.
3. Never trust client-supplied org_level, department, division_id, command_id or user metadata for authorization.
4. Validate all profile scope changes through the audited administrative RPC.
5. Prevent users from elevating their own scope or changing their own department/geographic assignment.
6. A Command department user cannot read another department's records in the same Command.
7. A Command user cannot read sibling Commands or another Division.
8. A Divisional user cannot read another Division.
9. A Divisional department user cannot read another department in the same Division.
10. A State department user cannot read other departments statewide.
11. State Overwatch can read statewide records across departments.
12. Field officers remain restricted to explicitly approved field workflows and their own Command.
13. Rank and title do not grant application access.
14. Transfers, promotions, demotions, suspensions and revocations must be audited.
15. UI navigation visibility is not a substitute for RLS.

## 6. UI and navigation consequences

- State Overwatch: State-level Overwatch and statewide oversight functions.
- State Departments: State-level department workspace, with no cross-department access.
- Divisional Overwatch: one Division's Overwatch and subordinate Commands.
- Divisional Departments: one department across one Division's Commands.
- Command Overwatch: one LGA or LCDA Command and its permitted subordinate scope.
- Command Departments: one department within one Command.
- Division management views must not be available to Division- or Command-scoped users unless explicitly needed for their assigned workflows.
- Command management views must not be available to Command-scoped users as a statewide directory.
- Admin/system administration remains a separate platform-control permission and must not be inferred from State Overwatch or any department role.

## 7. Staging implementation order

1. Reconcile the current database and frontend references to station/station_id.
2. Add explicit parent_command_id for LCDA-to-LGA hierarchy, with integrity constraints.
3. Add or validate a canonical department registry and scoped profile constraints.
4. Install PostGIS in staging and establish private geospatial dataset metadata and geometry storage.
5. Seed the five Divisions and the reconciled 20 LGA / 37 LCDA Command directory.
6. Import only supplied, authoritative, verified boundary geometries.
7. Replace centroid-only routing with validated point-in-polygon routing and written-address corroboration.
8. Rebuild RLS and server-side authorization against the six approved Overwatch/department combinations plus restricted field-officer access.
9. Run positive and negative cross-scope regression tests before any staging release candidate is considered.

## 8. Explicit non-actions

This document does not authorize production changes, production deployment, production data inspection, account creation, officer appointment, privilege elevation, or use of unverified geospatial geometry. Staging database changes must be applied and verified separately. No active geofence may be created from a feature with null geometry.
