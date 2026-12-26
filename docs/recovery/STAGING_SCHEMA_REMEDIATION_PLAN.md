# Community Policing — Staging Schema Remediation Plan

**Status:** Detailed implementation plan; design only, no migration applied by this document.  
**Date:** 2026-12-26  
**Branch:** qa/staging-recovery  
**Target:** Isolated Supabase staging project `lyehnkjstbdvpkikvgfm`  
**Production:** `ckrcqevyxbvfzeirdbbv` — read-only and out of scope.

## 1. Purpose and decision

Prepare the existing 30-table staging schema for the authoritative State / Division / Command hierarchy. This plan is based on the actual staging column inventory and the recovered frontend's current data operations.

Implement additively and in ordered phases. Do not grant broader access while ownership fields are nullable or relationships are unresolved. Existing legacy free-text fields remain for display/compatibility but must not be authorization keys.

This plan does not create users, assign the State Overwatch identity, copy production records, deploy frontend code, or alter production.

## 2. Authority model to encode

Departments:
- Admin
- Ops
- Intelligence
- Provost
- Transport & Logistics
- Parade

Authority levels:
- `state_overwatch`
- `state_department`
- `division_overwatch`
- `division_department`
- `command_overwatch`
- `command_department`
- `officer` (only if the officer-tier workflow is retained after review)

Only the protected State Overwatch principal has global access. Overwatch at Division and Command levels covers all six departments only inside its assigned geography. Department authorities remain restricted to their one department at their assigned geography.

Do not derive authority from `role='admin'`, `police_role`, `access_scope='full'`, display names, or client-supplied request values.

## 3. Existing schema facts verified in staging

The inspected staging schema currently has:
- `profiles`: account role, police_role, department, org_level, division_id/name, command_id/name, access_scope, read_only.
- `officer`: department, org_level, division_id/name, command_id/name, station_id.
- `case`: department, division_id, command_id, lead_officer_id, created_by.
- `incident`: department, division_id, command_id, assigned/reporter officer IDs, address_command_id.
- `station`: division_id and command_id.
- `command`: division_id and station_id.
- `case_note` and `evidence`: required case_id columns, but no FK currently.
- `patrol_assignment`: incident_id required; vehicle_id and lead_officer_id optional, no FKs.
- `occurrence_book`: station_id, officer_id, related_incident_id, related_case_id; no FKs.
- `vehicle`: assigned_station is text only.
- `camera`: location/LGA/zone text only; no canonical geography IDs.
- `body_cam_recording`: officer_id optional; case_ref is text.
- `drone`: assigned_pilot is text.
- `drone_mission`: drone_id required; pilot and area are text.
- `plate_scan`: camera_id and vehicle_id optional; scanned_by is text.
- `surveillance_record`: case_ref text only.
- `suspect`: linked_cases text only.
- `watchlist`: reference_id and linked_case_ref text only.
- `informant`: handler_officer_id optional; associated_cases text.
- `link`: polymorphic source_type/source_id and target_type/target_id.
- `reward_points`: related_incident_id optional; participant_ref text.
- `audit_log`: actor_id optional; entity/entity_id text.
- `notification`: user_id text; no explicit geographic/audience scope columns.

These findings are schema-only. Staging has no production application data; empty-table checks cannot establish production referential integrity.

## 4. Proposed additive schema changes

### 4.1 Profiles and protected State Overwatch registry

Add to `public.profiles`:
- `authority_level text NULL` initially.
- A later validated CHECK constraint limiting values to the approved authority levels.
- A later combination constraint enforcing the geography/department combinations below.

Create `private.state_overwatch_registry`:
- `singleton_key boolean PRIMARY KEY DEFAULT true CHECK (singleton_key)`
- `user_id uuid NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE RESTRICT`
- `assigned_at timestamptz NOT NULL DEFAULT now()`
- `assigned_by uuid NULL`
- `succession_reference text NULL`

The registry must have RLS enabled and no table privileges for anon/authenticated. No ordinary application RPC may insert, update or delete this registry. Initial bootstrap and any succession/recovery require a separately reviewed operator-controlled procedure with independent identity verification and audit evidence. The application must not silently bootstrap State Overwatch based on the first account or a profile role.

Decision: support controlled succession rather than immutable identity, but only through that independent procedure. Never allow an ordinary State Overwatch UI action to demote/delete the sole registered principal without a separately verified successor and atomic handover.

### 4.2 Geography and department ownership

Add nullable UUID ownership columns first. Do not backfill from free-text values without a verified mapping.

| Table | Additive columns |
|---|---|
| vehicle | `station_id uuid` |
| camera | `division_id uuid`, `command_id uuid`, `station_id uuid` |
| drone | `division_id uuid`, `command_id uuid`, `assigned_pilot_officer_id uuid` |
| drone_mission | `division_id uuid`, `command_id uuid`, `department text`, `pilot_officer_id uuid` |
| body_cam_recording | `division_id uuid`, `command_id uuid`, `department text`, `case_id uuid` |
| plate_scan | `division_id uuid`, `command_id uuid`, `scanned_by_officer_id uuid`, `station_id uuid` |
| surveillance_record | `case_id uuid`, `division_id uuid`, `command_id uuid`, `department text` |
| suspect | `division_id uuid`, `command_id uuid`, `department text`, `created_by uuid` |
| watchlist | `division_id uuid`, `command_id uuid`, `department text`, `case_id uuid`, `suspect_id uuid`, `created_by uuid` |
| informant | `division_id uuid`, `command_id uuid`, `department text`, `sensitivity_level text` |
| reward_points | `division_id uuid`, `command_id uuid`, `department text`, `awarded_by_user_id uuid`, `citizen_account_id uuid` |
| audit_log | `division_id uuid`, `command_id uuid`, `department text`, `scope_source text` |
| notification | `audience_level text`, `audience_division_id uuid`, `audience_command_id uuid`, `audience_department text`, `created_by uuid` |

For tables with an existing authoritative parent (case, incident, officer, station, drone, camera), prefer a validated FK relationship and derive scope from that parent where possible. Scope snapshot fields are justified only where historical access must remain stable after reassignment; snapshot values must be written by trusted server logic and checked against the parent at creation.

### 4.3 Relationship tables

Create `public.suspect_case`:
- `suspect_id uuid NOT NULL REFERENCES public.suspect(id) ON DELETE RESTRICT`
- `case_id uuid NOT NULL REFERENCES public.case(id) ON DELETE RESTRICT`
- `created_at timestamptz NOT NULL DEFAULT now()`
- composite primary key (`suspect_id, case_id`).

This replaces authorization reliance on the free-text `suspect.linked_cases` field. Keep that field temporarily for legacy display only.

For `watchlist`, use the typed nullable `case_id` and `suspect_id` fields rather than treating `reference_id` as a trusted polymorphic relation. Add a constraint requiring exactly one typed target only after the frontend's watchlist use cases are confirmed. Existing text references remain display-only until reconciled.

For `link`, do not add arbitrary polymorphic FKs. Add a trusted relationship resolver that allow-lists entity types and verifies both endpoints exist and are in scope. Deny unknown types, missing endpoints and inaccessible endpoints. A later normalized relationship schema may replace this table after frontend impact analysis.

## 5. Foreign-key plan and ordering

Add FKs only after the target relationship has been validated and the parent uniqueness/index requirements are met.

Candidate constraints:
- `vehicle.station_id → station.id`
- `camera.division_id → division.id`
- `camera.command_id → command.id`
- `camera.station_id → station.id`
- `drone.division_id → division.id`
- `drone.command_id → command.id`
- `drone.assigned_pilot_officer_id → officer.id`
- `drone_mission.drone_id → drone.id` (currently required but unconstrained)
- `drone_mission.pilot_officer_id → officer.id`
- `body_cam_recording.officer_id → officer.id` and `case_id → case.id`
- `plate_scan.camera_id → camera.id`, `vehicle_id → vehicle.id`, `scanned_by_officer_id → officer.id`, `station_id → station.id`
- `surveillance_record.case_id → case.id`
- `suspect_case` FKs as specified above
- `watchlist.case_id → case.id`, `suspect_id → suspect.id`
- `informant.handler_officer_id → officer.id`
- `reward_points.related_incident_id → incident.id`, `citizen_account_id → citizen_account.id`
- `patrol_assignment.incident_id → incident.id`, `vehicle_id → vehicle.id`, `lead_officer_id → officer.id`
- `occurrence_book.station_id → station.id`, `officer_id → officer.id`, `related_incident_id → incident.id`, `related_case_id → case.id`
- `case_note.case_id → case.id`, `evidence.case_id → case.id`
- `audit_log.actor_id → auth.users.id` only if the audit retention and deleted-user policy explicitly support RESTRICT/SET NULL semantics.

Use `ON DELETE RESTRICT` for evidentiary and operational parent records. Do not cascade-delete occurrence-book entries, evidence, audit logs, incident records, case notes or surveillance evidence. For optional personnel references, prefer RESTRICT or SET NULL only after retention/legal review. Do not add FKs to text identifiers such as officer names, case_ref or station names.

Important: `command.division_id`, `station.division_id`, `station.command_id`, `profiles.division_id` and `profiles.command_id` must be validated for parent consistency. Add composite uniqueness/keys or validation triggers as needed so a command cannot be paired with a different division in a profile or row.

## 6. Geography consistency constraints

After parent FKs and verified mappings are complete, enforce:
- A command's division must exist and be its canonical parent.
- A station's command and division must agree with the command's division.
- A profile at State level has no division_id or command_id.
- A profile at Division level has exactly one division_id and no command_id.
- A profile at Command level has exactly one command_id and the division_id must equal that command's division_id.
- An officer's station, command and division must be mutually consistent.
- A row with command_id must have a division_id equal to its command's parent division.
- A row with a case_id inherits the case's authoritative division, command and department; client-supplied duplicate scope fields must not override the parent.
- A row with no validated parent or ownership remains inaccessible to restricted principals until assigned through a trusted reconciliation path.

Do not force NOT NULL on all new scope fields in the first migration. Use phased validation and NOT VALID constraints where PostgreSQL supports them, then validate after synthetic data tests and mapping.

## 7. Department normalization

Use canonical department values exactly:
- `Admin`
- `Ops`
- `Intelligence`
- `Provost`
- `Transport & Logistics`
- `Parade`

Before adding constraints, inspect existing distinct values in staging only. The frontend currently uses legacy terms and some tables have defaults such as Operations or Intelligence. Define a documented translation map (for example, `Operations` to `Ops`) only where semantics are unambiguous. Do not silently equate `Admin` account role with `Admin` department. Account `role` remains `user/admin`; department is a separate authorization dimension.

## 8. Profile administration architecture

The existing recovered Admin.jsx directly updates `profiles` fields. That path must be replaced before real accounts are provisioned.

Design one SECURITY DEFINER RPC, for example `private.manage_profile_authority(...)` or an exposed `public.manage_profile_authority(...)` wrapper if the API schema requires it. It must:
- use `auth.uid()` internally; never accept actor ID as a trusted parameter;
- validate caller profile and authority from the protected registry/database;
- prohibit self-change of authority, department and geography;
- prohibit State Overwatch assignment or replacement through ordinary app flows;
- enforce delegation boundaries for Divisional and Command Overwatch;
- prevent department heads from assigning cross-department or cross-geography roles;
- validate command/division parentage from database rows;
- support controlled grant, change, suspend and revoke operations;
- write immutable audit events through trusted code;
- reject all writes when caller is missing, invalid, suspended or read_only;
- avoid arbitrary JSON updates or dynamic SQL;
- have explicit minimal EXECUTE grants and fixed empty search_path.

Do not implement until the full permission matrix and audit schema are reviewed. The frontend must be updated to call this RPC and show only roles the server permits.

## 9. Row-level security policy consequences

After schema remediation, replace the current generic `is_admin()`-based policies with table-specific `can_access_scope` / `can_manage_scope` checks.

Key rules:
- State Overwatch global access is resolved only through the protected registry.
- State department roles are state-wide but department-limited.
- Divisional Overwatch sees all departments within its one division.
- Divisional department roles see one department within their one division.
- Command Overwatch sees all departments within its one command.
- Command department roles see one department within their one command.
- Officer access is only a deliberately approved self/assigned workflow.
- Unscoped or invalid rows fail closed for all restricted principals.
- Lookup metadata is filtered by hierarchy; no blanket authenticated SELECT on all commands/divisions/stations.
- `profiles` reads are self plus permitted delegated scope; direct client profile authority writes are removed.
- `notification` ownership is per-user. Broadcast visibility requires explicit audience scope and an authorized creator; `user_id='all'` is not an access bypass.
- `audit_log` is append-only to application principals and read by scope.
- `officer_credential` and `push_config` remain without client table grants.
- `citizen_account`, `reward_points`, citizen RPCs and public submissions require separate minimization and abuse-control design.

## 10. Migration sequence

### Migration A — authority and ownership columns (additive)
- Add `profiles.authority_level`.
- Create private singleton registry table and revoke client access.
- Add nullable canonical ownership/relationship columns.
- Create suspect_case.
- Add non-unique indexes for new FK candidates.
- No broad RLS policy changes and no user provisioning.

### Migration B — FK and consistency constraints
- Run preflight orphan/duplicate checks.
- Add safe FKs and consistency enforcement.
- Keep unverified rows quarantined/inaccessible.
- Validate constraints only after all preconditions pass.

### Migration C — trusted scope and authority helpers
- Implement helpers based on auth.uid(), registry, profile state and canonical parent relationships.
- Use fixed empty search_path, schema qualification and minimal grants.
- Test helper behavior under authenticated roles before policy rollout.

### Migration D — complete table-by-table RLS replacement
- Replace all generic admin bypasses.
- Apply per-table read/write rules.
- Restrict lookup, notification, profile, audit, citizen and sensitive intelligence tables.
- Remove direct profile update grants.

### Migration E — profile administration RPC and audit
- Add controlled server-side provisioning/authority management.
- Add immutable audit event pathway.
- Update Admin.jsx to use the RPC; no direct profile authority updates.

### Migration F — authenticated API and frontend regression
- Create synthetic identities only after safe provisioning is ready.
- Test every authority level and negative cross-scope scenarios.
- Run full recovered frontend workflow tests against staging.

Each migration is a separate reviewed file and separate apply step. Stop on any unexpected schema drift or failed precondition.

## 11. Mandatory preflight checks

Before Migration A:
- Confirm staging project is active and linked to the expected staging account.
- Confirm all staging tables are empty or enumerate only synthetic fixtures; never export production data.
- Re-check column names/types and constraints.
- Confirm no existing object-name conflicts.

Before Migration B:
- For every candidate FK, count orphan references.
- Confirm uniqueness and index coverage.
- Validate command/division/station relationships.
- Resolve duplicate/ambiguous case references only through explicit reviewed mapping.
- Do not infer IDs from names where duplicate names are possible.

Before Migration D:
- Produce a full 30-table CRUD-by-authority matrix.
- Enumerate every existing policy and grant and map it to replacement rules.
- Confirm PostgREST exposed schemas and private schema access model.
- Confirm citizen-facing functions and Edge Function boundaries.

## 12. Unresolved decisions that block implementation

1. **Officer workflow:** Confirm whether officers have a login account and what records they may access, or whether `officer` remains only a personnel record without app authentication. Do not assume officer self-service.
2. **Department naming:** Confirm whether the canonical label in the UI is `Ops` or `Operations`. The authorization model uses `Ops`; recovered data defaults include `Operations`.
3. **Watchlist target model:** Confirm whether a watchlist item may target a case, suspect, vehicle, person, or other entity. The typed relation design must reflect actual use.
4. **Citizen-account administration:** Confirm which non-State-Overwatch role, if any, administers citizen accounts and reward records.
5. **Informant compartment:** Confirm whether informant records are Intelligence-only even for other Overwatch authorities, or whether Overwatch retains full access within assigned geography as specified by the current hierarchy.
6. **Historical evidence access:** Confirm whether scope snapshots must preserve access at time of recording/mission or whether access follows the current parent case/station assignment. Recommended default: immutable scope snapshot for evidentiary records, with current-parent consistency validation at creation.

Do not block additive column design on these decisions, but do not finalize constraints, policies or profile provisioning until the relevant decisions are resolved.

## 13. Explicit non-actions

This plan has not:
- applied any migration to staging or production;
- created Auth users or profile records;
- assigned State Overwatch;
- copied production data, secrets or credentials;
- changed RLS policies, grants, Auth settings, API exposure, Edge Functions or Realtime;
- deployed or modified the live frontend.

## 14. Acceptance criteria

The schema-remediation phase is complete only when:
- all required canonical ownership columns and typed relationships exist;
- all FKs and consistency constraints are validated;
- unscoped records fail closed;
- no free-text label is used as an authorization key;
- hierarchy and department combinations are constrained;
- protected State Overwatch registry has no client access;
- every table has an approved CRUD-by-authority matrix;
- profile administration has a reviewed server-side design;
- migration scripts are committed, repeatable and tested in staging;
- the frontend contract is documented before account provisioning.

**This document is a design plan, not implementation or security sign-off.**
