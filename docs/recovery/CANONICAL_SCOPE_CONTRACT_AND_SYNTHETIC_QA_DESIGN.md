# Community Policing — Canonical Scope Contract and Synthetic QA Fixture Design

**Date:** 2026-12-26  
**Status:** Authorization contract for staging implementation; synthetic fixture design only.  
**Environment:** Isolated staging project `lyehnkjstbdvpkikvgfm`.

## 1. Purpose

Define one consistent authorization vocabulary and scope-inheritance rule before writing hierarchy helper functions or replacing RLS policies. This contract is designed to prevent department, geography and role fields from being interpreted differently by different tables.

## 2. Canonical vocabulary

### Authority level

Only these values are valid:

- `state_overwatch`
- `state_department`
- `division_overwatch`
- `division_department`
- `command_overwatch`
- `command_department`
- `officer` — reserved; do not assign until officer login/self-service scope is approved.

### Organizational level

- `State`
- `Division`
- `Command`

### Department

Canonical database values:

- `Admin`
- `Ops`
- `Intelligence`
- `Provost`
- `Transport & Logistics`
- `Parade`

The recovered frontend and some existing schema defaults use `Operations`. For authorization, map the unambiguous legacy value `Operations` to `Ops` through a documented server-side normalization. Do not silently map unrelated values. Account `role='admin'` is not the same as department `Admin`.

## 3. Authority/profile combination contract

| authority_level | org_level | division_id | command_id | department |
|---|---|---|---|---|
| state_overwatch | State | NULL | NULL | NULL |
| state_department | State | NULL | NULL | exactly one canonical department |
| division_overwatch | Division | required | NULL | NULL |
| division_department | Division | required | NULL | exactly one canonical department |
| command_overwatch | Command | required and equal to command parent division | required | NULL |
| command_department | Command | required and equal to command parent division | required | exactly one canonical department |
| officer | unresolved | unresolved | unresolved | unresolved |

Additional requirements:
- A profile must have an active/valid Auth identity.
- `read_only=true` prohibits every write regardless of authority.
- `profiles.role` remains account state only (currently `user/admin`); it never grants operational authority.
- `police_role` and `access_scope` are display/legacy fields and must not independently grant data access.
- The protected singleton registry is the only source of State Overwatch identity. A profile field alone cannot grant it.
- Reject duplicate State Overwatch assignments and all ordinary client-side attempts to claim or change it.

## 4. Record scope contract

### Canonical scope tuple

For authorization, represent a record's effective scope as:

`(division_id, command_id, department)`

A record may be State-scoped only when its data model explicitly defines a State-wide department record. A missing geography value must not be interpreted as global access.

### Scope inheritance order

Use the first valid authoritative parent relationship:

1. **Case-linked evidence/notes/surveillance/body-camera records:** inherit the parent case's division, command and department. The typed `case_id` is authoritative. Duplicated scope columns, if retained for immutable historical snapshots, must be written by trusted code and validated against the parent at creation.
2. **Incident-linked assignments/occurrence/rewards:** inherit from the incident's validated scope and department where the record is incident-specific. Do not trust a text case_ref or incident title.
3. **Station-owned resources:** derive division and command from the station's canonical IDs. This includes vehicles and fixed cameras when station deployment is their ownership model.
4. **Officer-owned resources:** derive scope from the referenced officer only where ownership is genuinely personnel-based. Record creation-time snapshots for evidentiary material where later officer reassignment must not rewrite historical access.
5. **Independent operational resources:** require trusted division_id/command_id/department written by an authorized server-side workflow. Examples include drones, missions, informants and standalone surveillance.
6. **User-generated records:** derive actor identity from `auth.uid()`; never accept a client-supplied created_by/actor ID as proof of authority.

### No scope inference from labels

The following are not authorization keys:
- names of divisions, commands, stations or officers;
- LGA names, free-text location, zone or address;
- officer_name, assigned_pilot, handler_officer_name or scanned_by;
- case_ref, incident title, linked_cases, reference_id;
- `profiles.role`, `police_role` or `access_scope`.

They may be used for display/search after access has already been authorized.

## 5. Geography invariants

- A command belongs to exactly one division.
- A station belongs to one command and its division must equal that command's division.
- A Command profile's division must equal its command's division.
- An officer's station, command and division must agree.
- A station-owned resource's division/command must agree with its station.
- A case-linked record inherits the case scope.
- A row with contradictory or missing canonical scope is quarantined from restricted users until reconciled by a trusted process.
- A Division Overwatch account cannot see a command or division outside its assigned division.
- A Command Overwatch account cannot see division-level or other-command records.
- Department authorities cannot cross into another department even at the same geographic level.
- State department roles are State-wide only within their own department.
- Only State Overwatch has global cross-department and cross-geography access.

## 6. Read/write decision contract

For any row with a validated effective scope:
- State Overwatch: read/write all six departments throughout Lagos State, except immutable evidence/audit rules.
- State department: read/write only its department throughout State, subject to record-specific controls.
- Division Overwatch: read/write all six departments within its division.
- Division department: read/write only its department within its division.
- Command Overwatch: read/write all six departments within its command.
- Command department: read/write only its department within its command.
- Officer: deny by default until explicit officer workflow is approved.
- Read-only profile: read only within its otherwise authorized scope.

Record-specific restrictions may be stricter than the general matrix (e.g. audit log append-only, occurrence-book chain immutable, evidence custody restrictions, informant compartment). No record-specific rule may broaden geography or department access.

## 7. Special table rules

### Profiles
- User may read own minimal profile.
- Managers may read only profiles within their delegated authority and scope.
- No direct client UPDATE of authority, role, department, division, command or read_only.
- Profile provisioning/changes use a narrowly scoped server-side RPC after real authenticated tests are possible.
- State Overwatch bootstrap/succession remains outside ordinary application RPC.

### Lookup tables
- Division, command and station reads must be filtered to the caller's permitted geography.
- A command's division and a station's command/ division relationship must be validated.
- Do not use blanket authenticated SELECT.

### Audit log
- Append-only to application principals; no client update/delete.
- Read filtered by effective scope and sensitivity.
- Trusted server code sets actor and scope; client-supplied actor fields are descriptive only.

### Notifications
- Personal notifications are visible only to their user identity.
- Broadcasts require explicit audience level, division/command and optional department, plus authorized creator.
- Legacy `user_id='all'` is not a visibility bypass.
- Push delivery credentials and delivery logs remain server-only unless a specific safe read view is approved.

### Informants and sensitive intelligence
- Apply the approved hierarchy as the baseline.
- Do not introduce an extra Intelligence-only compartment without an explicit policy decision; however, record-specific sensitivity can impose stricter access.
- Audit access to sensitive informant details.

### Citizen records and public endpoints
- Citizen self-service and anonymous report submission are separate trust boundaries.
- Do not grant broad police access to citizen PII merely because a role has a geographic scope.
- Review citizen RPCs for data minimization, enumeration resistance, abuse controls and rate limits independently.

### Evidentiary records
- Preserve occurrence-book hash-chain and audit immutability.
- Do not cascade-delete evidence, case notes, occurrence entries, incident records or audit events.
- Historical scope snapshot behavior must be finalized before enabling cross-table access.

## 8. Synthetic QA fixture design

Create synthetic data only in staging, with conspicuous `QA-` labels and no real personal data.

### Geography fixture

Use one synthetic representative command per each of the five actual divisions for initial policy boundary testing:
- Ikeja — `QA-IKEJA-CMD-01`
- Badagry — `QA-BADAGRY-CMD-01`
- Ikorodu — `QA-IKORODU-CMD-01`
- Lagos Island — `QA-LAGOS-ISLAND-CMD-01`
- Epe — `QA-EPE-CMD-01`

Use synthetic stations beneath each command. These are test fixtures, not claims about actual LG/LCDA command names or a replacement for the complete 57-command registry.

### Synthetic personnel

Use clearly synthetic identifiers and names, e.g.:
- `QA-OFFICER-IKEJA-01`
- `QA-OFFICER-BADAGRY-01`
- `QA-OFFICER-IKORODU-01`
- `QA-OFFICER-LAGOS-ISLAND-01`
- `QA-OFFICER-EPE-01`

No personal emails, phone numbers or real officer identities.

### Operational records

Create at least:
- one case and incident per representative command;
- one case note and evidence record per case;
- one patrol assignment linked to its incident, vehicle and officer;
- one occurrence-book entry per station;
- one vehicle, camera, drone and drone mission per selected scope;
- one body-camera record, plate scan and surveillance record with typed relationships;
- one suspect and watchlist item with typed case/suspect relationships;
- one informant fixture with synthetic handler;
- scoped notifications and audit fixtures through trusted test paths.

Keep all fixture narratives synthetic, non-sensitive and clearly labelled.

### Account fixtures

Do not create Auth users yet. First complete:
- helper-function design and security review;
- profile provisioning RPC;
- Admin.jsx migration away from direct profile updates;
- verified test account creation method.

Then create test principals for each authority tier using synthetic Auth identities. Never use the real State Overwatch account during tests.

## 9. Mandatory negative tests

- Division Overwatch cannot read another division's rows.
- Command Overwatch cannot read another command or division-level rows.
- Department roles cannot read a different department within the same geography.
- State department roles cannot read another department.
- Officer cannot access any protected table until the officer workflow is approved.
- Read-only principal cannot write, even if otherwise privileged.
- User cannot update their own authority/profile scope.
- Command profile cannot claim another division.
- Department head cannot self-promote to Overwatch.
- Client cannot insert/update/delete State Overwatch registry.
- Unscoped and mismatched rows are invisible to restricted users.
- Notification broadcast cannot be read outside audience scope.
- Audit log and occurrence-book records cannot be modified/deleted by client.
- Anonymous user cannot call privileged hierarchy or verification functions.
- Citizen RPCs do not reveal other citizens' records.

## 10. Decisions that remain explicit blockers

The following require owner confirmation before final policy behavior:
1. Whether officer accounts exist and what self-service records they may access.
2. Whether UI should display canonical `Ops` or legacy `Operations` (database authorization normalization will use `Ops`).
3. Which entity types a watchlist item can target beyond case and suspect.
4. Which authority administers citizen accounts and reward records.
5. Whether State/Division/Command Overwatch has unrestricted access to informant identity details or whether informant compartmentalization overrides Overwatch.
6. Whether evidentiary records use immutable creation-time scope snapshots or current-parent scope. Recommended: immutable creation-time scope for audit/evidentiary records, with parent linkage validated at creation.

No assumptions should be silently converted into permissions.

## 11. Implementation gate

Only after this contract is accepted and blockers resolved:
- add constraints and trusted scope functions;
- create synthetic fixtures in staging;
- test with authenticated synthetic principals;
- replace all 30 tables' policies;
- update frontend role management;
- complete regression and security testing.

No production changes or deployment are authorized by this document.
