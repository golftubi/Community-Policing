# Community Policing — Hierarchical Authorization Design (Staging)

Status: DESIGN ONLY. Not implemented or approved for production.
Target branch: qa/staging-recovery
Target database: isolated staging project lyehnkjstbdvpkikvgfm
Production is out of scope and remains untouched.

## 1. Governing authority model

Departments: Admin, Ops, Intelligence, Provost, Transport & Logistics, Parade.

| Authority | Geography | Department visibility |
|---|---|---|
| State Overwatch | Entire Lagos State | All six departments; sole globally unrestricted authority |
| State Admin / Intelligence / Operations | State | Assigned department only |
| Divisional Overwatch | One assigned division | All six departments within that division |
| Divisional Admin / Intelligence / Operations | One assigned division | Assigned department only |
| Command Overwatch | One assigned command | All six departments within that command |
| Command Admin / Intelligence / Operations | One assigned command | Assigned department only |

No additional department-head roles for Provost, Transport & Logistics or Parade are implied. Those departments are covered by Overwatch unless explicitly defined later.

## 2. Non-negotiable authorization invariants

1. State Overwatch is the only principal with global cross-division, cross-command and cross-department access.
2. The profile account flag role=admin must never grant global authority.
3. police_role is a display/operational designation, not a trusted sole authorization key.
4. Geography and department are derived from a protected profile assignment, never request parameters or client-supplied JWT metadata.
5. State profiles have no division/command assignment; Division profiles have exactly one division and no command; Command profiles have exactly one command and its parent division.
6. Department-limited principals cannot cross departments.
7. Overwatch principals can cross departments only within assigned geography.
8. Missing, invalid, disabled or read-only profiles fail closed for writes. Missing/invalid scope fails closed for reads.
9. No user may grant themselves State Overwatch, change their own scope or department, or promote another account beyond their delegation boundary.
10. Every Data API/RPC path must be protected in the database; frontend navigation is not a security boundary.
11. Audit records are append-only to application principals.
12. Credentials and push configuration are server-only.

## 3. Recommended profile authority representation

Add a constrained authority_level field with values:
- state_overwatch
- state_department
- division_overwatch
- division_department
- command_overwatch
- command_department
- officer (only if the existing officer-tier workflow is retained)

Retain role as account type and police_role as operational title. Do not infer Overwatch from a display label.

Use a protected singleton authority registry referencing auth.users(id), with a primary-key/singleton constraint, to identify the unique State Overwatch user. Authenticated and anon roles must have no write privileges. Assignment/replacement must be an operator-controlled, reviewed procedure. Do not provision or identify the account in this design.

Before implementation, decide whether the State Overwatch identity is immutable or whether controlled succession/recovery is required.

Add CHECK constraints for valid combinations:
- state_*: org_level=State, division_id NULL, command_id NULL
- division_*: org_level=Division, division_id NOT NULL, command_id NULL
- command_*: org_level=Command, command_id NOT NULL; command belongs to profile division
- department authorities use one of the six approved department names
- Overwatch department is NULL (or a documented neutral value); cross-department rights derive only from authority_level
- read_only=true never grants write access

Do not use access_scope=full as a global bypass.

## 4. Helper-function contract

Replace current helpers only after policies are inventoried and rewritten.

- private.is_state_overwatch(): true only for the protected singleton assignment and a valid active profile.
- private.auth_authority_level(): validated authority level; NULL for missing/invalid profile.
- private.auth_department(): department only for department-limited authorities.
- private.auth_division_id() / private.auth_command_id(): validated assigned geography.
- private.auth_read_only(): true for missing/invalid profile or explicit read-only.
- private.can_access_scope(row_division_id,row_command_id,row_department,row_owner_id): applies State Overwatch, geography, department and documented officer ownership.
- private.can_manage_scope(...): write counterpart, also rejecting read-only.
- private.can_access_case(case_id,...): parent-scope helper; false if parent is missing or ambiguous.

SECURITY DEFINER helpers require empty fixed search_path, schema-qualified objects, minimal EXECUTE grants, no dynamic SQL, and no client-controlled identity arguments. Use auth.uid() internally.

Retire private.is_admin(). If compatibility requires retaining it, it must mean State Overwatch only, and all ambiguous uses must be removed.

## 5. Table-by-table scope design

| Table | Scope source / proposed rule |
|---|---|
| profiles | State Overwatch sees all. Other authorities see profiles within delegated geography and department; self-read allowed. Updates through controlled admin RPC, not direct table updates. |
| officer | Direct org_level, division_id, command_id and department. Officer self/assigned access only if explicitly retained. |
| division | State Overwatch and State-level roles may list state divisions as minimal reference metadata. Division/Command users see only their assigned division. Avoid exposing unnecessary commander personnel details. |
| command | State Overwatch and State-level roles may list state commands; Division users see commands in their division; Command users see their own command. |
| station | Direct division_id and command_id; same geography rule. |
| incident | Direct division_id, command_id and department. Citizen-sourced records do not bypass normal scope. Validate routing and address_command_id consistency. |
| case | Direct division_id, command_id and department. Creator ownership does not replace authority scope except a deliberately defined officer workflow. |
| case_note | Inherit from case through case_id; deny if parent absent. Add FK after orphan checks. |
| evidence | Inherit from case through case_id; deny if parent absent. Add FK after orphan checks. |
| occurrence_book | Inherit geography from station_id; validate station/command/division. Preserve hash-chain controls. |
| patrol_assignment | Inherit from incident_id and validate vehicle/officer assignments. No current FK. |
| vehicle | assigned_station is text only. Add canonical station_id; never authorize by free-text station name. |
| camera | Has LGA/zone/location but no canonical division/command IDs. Add verified division_id, command_id and optional station_id. |
| body_cam_recording | Resolve officer_id to officer scope; consider immutable scope snapshot or incident/case relation for historical access. Do not rely on free-text location. |
| drone | Add explicit division/command ownership and assigned pilot officer linkage. |
| drone_mission | Inherit from drone/pilot and persist mission scope snapshot so reassignment does not change historical access. |
| plate_scan | Resolve camera and scanned_by officer; add validated camera/station relation and persist scope. |
| surveillance_record | case_ref is text only. Add case_id and explicit scope snapshot; do not authorize by case_ref alone. |
| suspect | linked_cases is not a reliable relational scope key. Add case relationship table and scope snapshot; otherwise deny unscoped records to ordinary users. |
| watchlist | reference_id/linked_case_ref are polymorphic/text. Replace with validated typed relationship or junction table and scope metadata. |
| informant | Resolve handler_officer_id; add explicit division/command ownership and sensitivity compartment. Intelligence only by default; Overwatch within geography. |
| link | Polymorphic source/target IDs are not FK-enforced. Permit access only if caller can access both linked records; deny orphan/unknown types. |
| citizen_account | No geographic owner. Restrict direct access to State Overwatch and explicitly authorised state citizen-administration workflow. |
| reward_points | Scope from related incident or validated participant; deny broad access when relationship is missing. Protect awarding from client tampering. |
| notification | User sees own notifications. Broadcasts require explicit audience/scope metadata; user_id=all must not be a global bypass. |
| audit_log | State Overwatch global; lower authorities only entries whose actor/entity scope is within their authority. Append-only; trusted trigger/RPC writes. |
| push_subscription | User manages own subscription; any administrative access must be necessary and scoped. |
| push_delivery_log | Server-only or owner-only minimal diagnostics; no broad payload/error exposure. |
| officer_credential | No client grants or Data API exposure; trusted server-side only. |
| push_config | No client grants or Data API exposure; trusted server-side only. |

## 6. Required schema remediation before policy rollout

Proposed staging additions/relationships, subject to orphan and duplicate checks:
- vehicle.station_id
- camera.division_id, camera.command_id, optional station_id
- drone.division_id, drone.command_id, assigned_pilot_officer_id
- drone_mission scope snapshot and validated drone_id
- surveillance_record.case_id, division_id, command_id, department
- suspect scope fields and suspect_case relationship table
- watchlist scope fields and typed reference relationship
- informant.division_id, command_id and sensitivity fields
- body_cam_recording scope snapshot and validated officer relation
- plate_scan validated camera/station/officer relations
- patrol_assignment validated incident, vehicle and officer relations
- reward_points validated incident/participant relationship
- audit_log scope metadata written by trusted code
- notification audience scope fields for controlled broadcasts

Never populate new geography columns from unverified free-text labels. Unmapped rows remain inaccessible to restricted roles until reconciled.

## 7. Profile administration and anti-escalation

The recovered frontend currently updates profiles directly and allows selection of role, police_role, org_level, department, division, command, access_scope and read_only. This is incompatible with the intended hierarchy.

Replace direct profile updates with a controlled SECURITY DEFINER admin RPC. It must:
- prohibit self-edit of authority fields;
- allow State Overwatch to provision any non-State-Overwatch role;
- allow Divisional Overwatch to manage only permitted accounts within its division;
- allow Command Overwatch to manage only permitted accounts within its command;
- allow department heads only explicitly approved subordinate/officer workflows;
- prohibit lower authorities from creating or reassigning State Overwatch;
- validate division/command parentage server-side;
- record every grant, revoke, scope/read_only change and failed elevation attempt;
- prevent ordinary flows from removing/demoting the sole State Overwatch identity.

Remove direct client INSERT/UPDATE/DELETE grants on profiles. Retain self-read through RLS.

## 8. Audit, citizen endpoints and push

- audit_log: no client UPDATE/DELETE; append through trusted server function/trigger.
- get_citizen_summary(phone): review phone enumeration, consent, rate limiting and response minimisation. Keep anonymous access disabled in staging until reviewed.
- submit_citizen_report(...): validate inputs, rate limiting, abuse controls, media URL constraints, duplicate handling and reward integrity. Keep anonymous access disabled in staging until reviewed.
- Push dispatch remains disabled in staging until a staging-only Edge Function and secrets are configured. Never copy production secrets.
- Verify API schema exposure and grants for officer_credential and push_config; RLS alone is insufficient.

## 9. Migration and verification gates

Do not apply policy migrations until:
1. Orphan/duplicate checks are complete for every proposed FK.
2. Canonical geography mapping rules are agreed for legacy rows.
3. Role labels and department values are normalised.
4. State Overwatch bootstrap/recovery is defined.
5. Every table has explicit CRUD rules by authority.
6. Parent-child access tests are written.
7. Admin RPC and audit design are reviewed.
8. Frontend role editor replacement is scheduled before real accounts are provisioned.

Then test with synthetic users for all authority classes and at least two divisions/commands. Test cross-department/geography denial, self-escalation denial, read-only denial, missing-profile denial, linked-record inheritance, broadcasts, audit immutability and State Overwatch global access. Use actual authenticated API requests, not only SQL role simulation.

## 10. Current status

This is a proposed design based on recovered staging schema, frontend source audit and current staging policies. It is not implemented and is not a security sign-off. No staging migration is applied by this document. Production remains untouched.
