# Community Policing — Staging Relationship and Geography Preflight (Phase B)

**Date:** 2026-12-26  
**Environment:** Isolated staging only  
**Project ref:** `lyehnkjstbdvpkikvgfm`  
**Status:** Read-only preflight completed; no migration applied in this phase.

## 1. Scope

Checked candidate parent-child references introduced or identified by the schema-remediation plan, and verified whether staging contained records requiring mapping.

No production tables or application rows were queried. No writes were performed.

## 2. Candidate relationship checks

The following 32 candidate references were checked by left-joining child references to their intended parent primary keys:

- case_note → case
- evidence → case
- patrol_assignment → incident, vehicle, officer
- occurrence_book → station, officer, incident, case
- informant → officer
- drone_mission → drone
- plate_scan → camera, vehicle, officer
- watchlist → case, suspect
- surveillance_record → case
- body_cam_recording → case, officer
- drone → assigned pilot officer
- vehicle → station
- camera → station, command, division
- drone → command, division
- command → division
- station → command, division
- officer → command, division
- profiles → command, division

**Observed result:** all 32 checks returned zero rows and zero orphan references.

**Critical limitation:** every child and parent table involved was empty. These are vacuous zero counts, not proof of production referential integrity and not sufficient evidence to validate production constraints.

## 3. Staging table population check

All 25 inspected tables returned zero rows:

`audit_log`, `body_cam_recording`, `camera`, `case`, `case_note`, `command`, `division`, `drone`, `drone_mission`, `evidence`, `incident`, `informant`, `link`, `notification`, `occurrence_book`, `officer`, `patrol_assignment`, `plate_scan`, `profiles`, `reward_points`, `station`, `surveillance_record`, `suspect`, `vehicle`, `watchlist`.

No staging production-like records were found to map. No seed data was inserted.

## 4. Relationship and ownership risks still open

The following relationships are not yet enforceable from the existing legacy fields alone:

- Vehicle assigned_station is text; new station_id is nullable.
- Camera location, LGA and zone are text; new division/command/station IDs are nullable.
- Drone location and assigned_pilot are text; canonical ownership and pilot IDs are nullable.
- Drone mission area/pilot are text; canonical geography and pilot IDs are nullable.
- Body camera case_ref and uploaded_by are text; new case_id is nullable.
- Plate scan scanned_by and camera/vehicle labels are text; typed references are nullable.
- Surveillance record case_ref is text; new case_id is nullable.
- Suspect linked_cases is text; normalized suspect_case exists but has no client policy or data.
- Watchlist reference_id and linked_case_ref are text; typed case/suspect IDs are nullable.
- Informant associated_cases and handler name are text; officer handler ID exists but remains optional.
- Reward participant_ref and awarded_by are text; typed actor/participant fields are nullable.
- Audit actor_role/entity/entity_id remain descriptive fields; new scope ownership fields are nullable.
- Notification user_id is text and audience scope fields are nullable.
- Polymorphic link source_type/source_id and target_type/target_id cannot be protected by ordinary foreign keys without a type-aware resolver.

These fields must not be treated as authoritative access scope. Restricted RLS must fail closed until trusted IDs and scope have been validated.

## 5. Geography consistency

No command, division, station, officer or profile rows exist in staging, so cross-parent consistency cannot be measured yet. The following rules remain mandatory for later constraints and trusted write paths:

- A command belongs to one canonical division.
- A station's command and division must agree.
- A profile at State level has neither division nor command ID.
- A Division profile has one division ID and no command ID.
- A Command profile has one command ID and the division ID of that command.
- An officer's station, command and division must agree.
- A scoped record's command and division must agree.
- Case-linked records derive department/geography from the case, not client-supplied text.

## 6. Decision

Do **not** add the full set of foreign keys or NOT NULL constraints yet. Empty staging data does not test the real mapping problem, and several references need product semantics or trusted server-side population first.

The additive Phase A columns remain nullable and client-inaccessible where newly created tables are concerned. This is safer than imposing unverified mappings or granting access to unscoped records.

## 7. Next work

Before Phase C helper functions and RLS replacement:

1. Finalize the authority-level and department value constraints.
2. Define canonical scope inheritance per table.
3. Define typed relationship and historical-evidence rules.
4. Create a synthetic seed dataset covering all five divisions, representative commands/stations, departments, personnel and linked operational records.
5. Add safe FK/consistency constraints against that synthetic dataset in staging.
6. Test fail-closed access before enabling any new client grants.

Synthetic test records must be clearly labelled and must never resemble or contain real citizen/officer PII.

## 8. Explicit non-actions

- No staging or production DDL/DML in this phase.
- No production records queried, copied or exported.
- No Auth users or profiles created.
- No FK constraints added.
- No RLS policies or grants changed.
- No deployment performed.

**Conclusion:** Phase B preflight is complete, but referential integrity is not yet demonstrated. The next safe step is to finalize the canonical scope contract and build a synthetic staging fixture, then validate constraints and RLS against it.
