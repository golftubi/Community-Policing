# Officer Identity Linking and Incident Geographic Attribution Design

**Status:** Design specification; no migration applied  
**Branch:** `qa/staging-recovery`  
**Date:** 26 December 2026  
**Environment:** Isolated staging design only; original Supabase remains read-only

## 1. Purpose and confirmed rules

This document specifies the two prerequisites for enabling officer accounts safely:

1. A verified one-to-one relationship between an Auth login and an existing officer personnel record.
2. A trusted process for assigning a submitted incident to its correct command and division without trusting client-supplied labels or coordinates alone.

Confirmed owner requirements:
- Every officer has an individual login.
- Officer dashboards and permissions vary by verified operational designation; Field Officer is the lowest privilege tier.
- Every active, linked, non-read-only officer can submit a new incident, regardless of rank or department.
- Only active, linked, non-read-only Intelligence officers may submit evidence.
- Neither submission permission grants unrestricted read access or general update/delete rights.

This document is not authorization to create real officer accounts, change production or enable officer RLS policies.

## 2. Current staging schema facts

The isolated staging schema currently contains:
- `public.officer.id` as the personnel record primary key; it also contains rank, `lnsc_role`, department, org level, division/command/station IDs, status, and legacy display/contact fields.
- `public.profiles.id` linked to Auth user identity by the existing profile foreign key; profiles also contain legacy role, police_role, department, org level, division/command, access_scope, read_only and the new nullable authority_level.
- No protected officer-to-Auth mapping table yet.
- `public.incident` contains `reporter_officer_id`, `created_by`, `department`, `division_id`, `command_id`, `address_command_id`, latitude/longitude, GPS accuracy/captured flags, routing method/confirmed/note/distance, plus free-text location/LGA/state.
- `public.command` has division_id and optional latitude/longitude centroid fields with `centroid_verified`; it does not currently contain a verified geographic boundary polygon.
- `public.station` and `public.officer` have typed geography IDs but also legacy names/text fields.
- The staging database is empty. No production application rows or officer identities were copied.

The current schema facts do not prove that the legacy records or GPS routing logic are reliable enough to authorize geographic access.

## 3. Officer identity model

### 3.1 Protected mapping table

Recommended design: create a non-exposed table `private.officer_auth_identity` rather than placing an Auth user ID in a client-writable personnel row.

Proposed columns:
- `auth_user_id uuid primary key references auth.users(id) on delete restrict`
- `officer_id uuid not null unique references public.officer(id) on delete restrict`
- `status text not null` constrained to `pending`, `active`, `suspended`, `revoked`
- `linked_at timestamptz`
- `linked_by uuid` (trusted provisioning actor)
- `suspended_at timestamptz`
- `revoked_at timestamptz`
- `reason_code text` (controlled non-sensitive reason)
- `created_at timestamptz not null default now()`
- `updated_at timestamptz not null default now()`

Constraints and invariants:
1. One Auth identity maps to at most one officer.
2. One officer maps to at most one Auth identity, including suspended/revoked rows; reactivation uses the existing mapping, not a second identity.
3. No cascade delete from Auth to personnel or personnel to Auth.
4. No anon/authenticated direct SELECT, INSERT, UPDATE or DELETE on this table.
5. Mapping is changed only by narrowly scoped trusted provisioning functions.
6. A mapping is active only when Auth user exists, profile exists, officer status is Active, mapping status is active, and profile/account suspension/read-only checks pass.
7. No automatic matching by email, phone, name, rank, service number or other text. These may help an authorized administrator find a candidate record but never establish identity by themselves.
8. Duplicate, ambiguous, inactive or inconsistent links fail closed and require administrative reconciliation.

### 3.2 Relationship to profiles

- `profiles.id` remains the Auth user UUID and the login's profile row.
- The protected mapping links that same Auth UUID to exactly one `officer.id`.
- The profile's department and geography are not independently authoritative for officer permissions. For an officer principal, trusted officer personnel assignment is the operational source; any mirrored profile fields must match it or the account is disabled pending reconciliation.
- Do not set `profiles.role='admin'` to make an officer login work.
- Do not use `user_metadata`, client JWT custom metadata or browser-supplied claims as the source of officer rank, department or scope.
- Officer authority should be represented explicitly as `authority_level='officer'` only after all officer identity and policy gates pass. Until then it remains unset and the officer receives no app access.

### 3.3 Account provisioning lifecycle

1. An authorized manager searches/selects an existing officer personnel record within their delegated geography.
2. A trusted provisioning service verifies the manager's scope, officer record status, uniqueness and required contact channel.
3. The service creates/invites an Auth user using the supported Auth Admin API from a trusted server environment; no service-role key enters the browser.
4. A profile is created by the existing Auth trigger or trusted provisioning path and validated.
5. The service inserts the protected mapping and sets the profile's officer authority only after all checks succeed.
6. The officer receives a one-time invitation or recovery link; no password is generated, displayed to an administrator, or stored in the personnel table.
7. The officer signs in, completes recovery/first-login steps and is required to establish a secure credential.
8. Every lifecycle action writes a tamper-resistant audit event with actor, target officer, action, timestamp and scope.

The existing Auth trigger `private.handle_new_user()` creates profiles, but it does not establish officer identity. Do not infer a personnel mapping from the trigger's profile name/email fields.

### 3.4 Suspension, transfer and termination

- Suspension sets mapping status to suspended and blocks officer operations immediately; it must not delete the Auth user or personnel record.
- Revocation removes the active mapping permission but preserves historical linkage/audit history.
- Termination/inactivation of the officer record disables the account's operational access.
- Transfer changes the officer's canonical station/command/division only through a trusted workflow with effective timestamp, approver and reason.
- After transfer, the current scope is the new verified scope. Previous command/division access is denied immediately unless a separate time-limited historical access grant is approved.
- Existing access tokens may remain valid until expiry; sensitive RPCs must re-check current mapping/status in the database on each call. Do not rely on stale JWT claims.
- Password reset or email change never changes officer authority or mapping.

### 3.5 Administration boundaries

- Command/Division/State managers may provision only within their delegated authority and may not create or alter an equal/higher authority principal.
- Officer self-service cannot edit mapping, rank, department, command, division, station, authority_level, read_only or account status.
- Only State Overwatch may hold global officer oversight. State Overwatch identity itself remains controlled by the protected singleton registry and out-of-band bootstrap/succession.
- Exact delegation for State/Division/Command department heads must follow the approved hierarchy, not generic `profiles.role='admin'`.

## 4. Incident submission and attribution model

### 4.1 Separate the submitter from the incident location

For every officer-submitted incident:
- Submitter identity is derived from `auth.uid()` through the protected officer mapping.
- `reporter_officer_id` is set to the mapped officer record by trusted code.
- `created_by` is set to `auth.uid()`.
- The incident's geographic scope is determined from the incident's actual occurrence location, not automatically from the submitter's home command.
- The incident's operational department is determined by the validated intake/routing rules, not a browser-supplied department.
- The officer's current command is retained as reporter context/audit metadata where needed, not treated as the incident's location.

A field officer may report an incident occurring outside their own command. The system must route it to the correct command rather than falsely assigning it to the reporter's command.

### 4.2 Trust levels for location evidence

Treat each location source as evidence with a trust level, using the owner's confirmed standard: **official Lagos State boundary information + GPS + landmark corroboration**.

1. **Verified boundary resolution** — device or independently captured coordinates are tested against the approved Lagos State boundary dataset and the approved command/division polygons. Automatic scope confirmation is permitted only when the point resolves unambiguously to one command and its parent division, and the GPS quality checks pass.
2. **Landmark corroboration** — capture a recognisable nearby landmark or approved landmark reference alongside the GPS position and descriptive address. Landmark information supports human verification and helps detect inaccurate pins; it does not override official boundaries or independently confer command scope.
3. **Provisional location** — GPS, landmark, manually entered address, LGA text or nearest-centroid calculation suggests a location but does not yet prove jurisdiction.
4. **Unresolved/conflicting** — missing or poor-quality GPS, outside-Lagos position, boundary-edge or overlapping candidates, GPS/address/landmark disagreement, spoofing indicators, or unavailable/obsolete boundary reference data.

GPS is useful evidence but is not proof of truth: device location can be inaccurate or spoofed. A landmark can be misidentified or shared by more than one area. A command centroid is not a geographic boundary and nearest-centroid assignment must not authorize access.

### 4.3 Geographic boundary dependency

Before automatic geographic authorization:
- Obtain the official state, five-division and 57-LG/LCDA boundary reference from the appropriate Lagos State Government authority. The Office of the State Surveyor-General and its boundary/GIS functions are the recommended first technical contact; the exact issuing unit and dataset must be confirmed directly.
- Do not substitute an unofficial map, commercial map boundary or inferred polygon for the approved administrative dataset.
- Verify source provenance, publication date, coordinate reference system, topology, coverage gaps and overlaps; obtain documented State operational/legal approval before loading it.
- Record dataset version, cryptographic hash, source, approval, effective date and import timestamp. Retain prior versions so historical incident attribution can be reproduced.
- Confirm each of the 57 commands belongs to exactly one of the five divisions.
- Use point-in-polygon against approved boundaries, not centroid-distance assignment.
- Capture GPS coordinates, reported horizontal accuracy, capture timestamp and available device/location-quality metadata. Treat client/device GPS as evidence, not unforgeable proof.
- Capture a nearby landmark name/description and type (for example road junction, school, hospital, police facility, market, bus stop or bridge), plus descriptive address. A photograph may be optional where lawful, safe and operationally appropriate. Never require an officer to approach a dangerous scene to obtain a landmark/photo.
- Use these provisional staging-pilot thresholds, subject to field validation on representative devices and locations before production adoption: 0–15 m = high-confidence candidate; greater than 15 m through 50 m = provisional and requires corroboration; greater than 50 m or missing/unreliable accuracy = manual geographic verification. These thresholds do not override boundary ambiguity or landmark/address conflict.
- Resolve boundary-edge points, GPS uncertainty regions intersecting multiple polygons, offshore/out-of-state points, and GPS/address/landmark conflicts to a restricted review queue. A missing landmark should trigger review where the location cannot otherwise be corroborated; it should not prevent urgent report receipt.
- Do not invent polygons from names, centroids or text descriptions, and do not let a landmark override the approved boundary.
- The current staging inventory does not establish that PostGIS or verified command polygons are available. Extension availability and boundary data must be checked before implementation.

### 4.4 Intake state machine

Proposed incident scope states:
- `pending_location` — report accepted into a restricted intake queue; scope not yet verified.
- `provisional` — candidate command/division calculated but not trusted for normal restricted visibility.
- `confirmed` — location and scope validated by approved boundary resolver or authorized reviewer.
- `rejected` — duplicate, invalid, malicious or out-of-jurisdiction report rejected with audit reason.

Transitions:
- New officer report starts pending_location unless the approved boundary resolver can safely confirm it at submission.
- pending_location → provisional when a candidate is calculated.
- provisional → confirmed only through verified point-in-polygon or supervisor confirmation.
- pending_location/provisional → rejected only through an authorized, audited review.
- Confirmed scope cannot be changed by the submitting officer.
- A correction to a confirmed location requires a new audited review event; never silently rewrite the original location/scope history.

Recommended review chain: designated Command Operations reviewer for ordinary within-command cases; designated Divisional Operations reviewer for cross-command or disputed cases within the division; State Operations for cross-division or exceptional cases. Technical boundary-data or GIS interpretation disputes escalate to the State-approved GIS/boundary custodian. These are workflow responsibilities, not new unrestricted roles; actual appointments and delegated permissions must be configured before activation. Intelligence-sensitive content remains governed by Intelligence access rules; geographic review alone grants no access to intelligence material.

The exact status values and reviewer appointments/permissions must be finalized before a migration. Existing `routing_confirmed` is not by itself sufficient unless its setting is backed by the verified process above.

### 4.5 Safe visibility before scope confirmation

A submitted but unscoped incident must not be made globally visible to all officers or all commands.

Recommended pattern:
- Use a restricted intake table in the non-exposed `private` schema, or an equivalently protected intake workflow, for pending/unresolved reports.
- Intake is accessible only to the trusted intake service and specifically delegated reviewers.
- On confirmation, trusted code creates/promotes the incident into `public.incident` with canonical `division_id`, `command_id`, department, `reporter_officer_id` and `created_by`.
- If the existing public incident table must be used as the intake store, pending rows must have a dedicated state and explicit policies that deny ordinary principals until scope is confirmed. No NULL-scope global fallback.
- The chosen design must preserve report receipt time and evidence/audit trail across promotion. Urgent reports must be accepted even when GPS or connectivity is unavailable; they remain restricted pending verification. Any offline receipt/sync mechanism must undergo separate security testing.

### 4.6 Department attribution

The officer's department is not necessarily the department responsible for handling every incident. Separate:
- reporter's verified department (identity/audit context);
- incident operational department (routing responsibility);
- assigned handling department/officer (workflow assignment).

The client must not choose a privileged incident department. A controlled classification/routing rule or reviewer determines it. Unknown/ambiguous categories remain pending review rather than being silently mapped to a privileged department. Legacy `Operations` is normalized to canonical `Ops` only when unambiguous.

### 4.7 Required incident fields and validation

At intake validate:
- incident type/category from an approved list;
- concise title and description with size limits and sanitization;
- incident occurrence timestamp and received timestamp (server-generated received time);
- latitude/longitude bounds and GPS accuracy where supplied;
- location/address as descriptive text, not an authorization key;
- reporter identity from Auth mapping;
- source fixed to an officer-origin value, not client-chosen anonymous/citizen source;
- media metadata and URLs only under an approved upload process;
- duplicate/spam/rate limits and idempotency key;
- no client control of status, routing confirmation, command/division scope, assignment, points/rewards, approval or audit fields.

Do not silently overwrite citizen-origin incidents or public citizen-report attribution. Officer reports and citizen submissions remain distinguishable trust paths.

## 5. Proposed RPC/API contracts

These are interface contracts, not SQL code or deployed functions.

### 5.1 Provision officer login

`private.provision_officer_login(p_officer_id uuid, p_invite_email text)`
- Derives actor from `auth.uid()`.
- Verifies actor's management scope and target officer.
- Rejects existing active or historical duplicate mapping.
- Calls a trusted Auth Admin provisioning service; the database function must not expose service-role secrets.
- Creates/links the mapping only after Auth/profile creation is verified.
- Returns a minimal result, never password or secret material.
- Writes audit events.
- Must be idempotent and safe against concurrent duplicate requests.

### 5.2 Resolve officer principal

`private.current_officer_principal()`
- Uses `auth.uid()` only.
- Returns validated officer ID, active status, canonical department, division, command and station.
- Fails closed on missing, duplicated, suspended, mismatched or inactive identity.
- Never accepts a target user/officer ID as an authority selector.

### 5.3 Submit incident

`private.submit_officer_incident(...validated incident fields...)`
- Available to every active, linked, non-read-only officer regardless of department/rank.
- Derives author and reporter IDs from session mapping.
- Resolves or queues geographic scope using the approved process.
- Does not grant general incident SELECT/UPDATE/DELETE.
- Returns only receipt ID, submission timestamp and current intake state unless the caller has authorized access to the confirmed record.

A public-schema RPC, if required by Supabase client invocation, must have explicit grants only to authenticated and must internally call non-exposed validated logic; no anonymous execution. Prefer a thin invoker-facing wrapper with no broad bypass.

### 5.4 Submit evidence

`private.submit_intelligence_evidence(...)`
- Requires active officer mapping and canonical trusted department `Intelligence`.
- Requires valid authorized case/incident parent and geographic/assignment access.
- Sets uploader identity server-side.
- Enforces evidence chain-of-custody metadata.
- Does not allow a client to set verification, disposition, custody transfer or immutable fields.

## 6. Proposed schema additions for a later migration

No SQL is applied by this document. After the design is approved, the likely additive staging schema includes:
- Protected `private.officer_auth_identity` mapping table and constraints.
- Officer lifecycle timestamps/status if existing `officer.status` is insufficient.
- A restricted incident intake table or protected intake state/fields.
- Explicit incident attribution provenance: `scope_status`, `scope_source`, `scope_confirmed_by`, `scope_confirmed_at`, `boundary_dataset_version`, `received_at`.
- Versioned boundary-dataset registry with approval provenance and effective dates; incident scope history must retain the exact dataset version used at confirmation and must not be silently recalculated when a newer boundary release is loaded.
- GPS quality and landmark corroboration fields, including captured accuracy, capture time, landmark description/type and reviewer disposition.
- Typed reporter/officer relationship constraints for `incident.reporter_officer_id`.
- Verified command boundary storage after the approved geospatial extension/data source is confirmed.
- Immutable incident scope history table or append-only review events to preserve corrections and reassignment history.

Do not add NOT NULL/FK constraints to existing legacy columns until a trusted mapping and reconciliation plan exists. Staging is empty, so current zero-orphan checks do not establish historical integrity.

## 7. Threat model and negative tests

### Identity tests
1. One Auth user cannot link to two officer records.
2. One officer record cannot link to two Auth users.
3. A user cannot self-link or link another officer.
4. A user cannot change own mapping, rank, department, command, division, station or authority.
5. Matching email/name/phone alone never provisions an account.
6. Suspended/revoked mapping blocks all officer RPCs and RLS access.
7. Officer status inactive blocks access even if Auth user remains active.
8. Missing profile or mismatched profile/personnel scope fails closed.
9. Transfer immediately removes previous command access.
10. Repeated/concurrent invitation requests cannot create duplicate Auth users or mappings.
11. Admin cannot provision an officer outside delegated geography.
12. Officer cannot access protected mapping table directly.

### Incident attribution tests
1. Field officer submits incident in own command: accepted; correct command determined from approved location.
2. Field officer submits incident in another command: accepted; routed to actual occurrence command, not reporter's command.
3. GPS is missing: report enters pending_location; no broad visibility.
4. GPS accuracy is too poor: pending/manual review.
5. GPS point falls on command boundary or intersects multiple accuracy regions: manual review.
6. GPS conflicts with manually entered address: manual review.
7. Client forges command_id/division_id/address_command_id: ignored or rejected; trusted resolver determines scope.
8. Client forges reporter_officer_id/created_by: ignored or rejected; session identity is bound.
9. Client forges department/source/status/routing_confirmed/assigned_officer_id: ignored or rejected.
10. A confirmed incident cannot be moved by the reporter.
11. Scope correction creates an immutable review event.
12. Pending incident is invisible to ordinary officers and departments.
13. Confirmed incident is visible only under the hierarchy and additional assignment rules.
14. Citizen-origin submission path remains separate and unaffected.
15. Anonymous user cannot call officer incident RPC.
16. Read-only, suspended, inactive or unlinked officer cannot submit.

## 8. Implementation order

1. Identify the exact official Lagos State boundary dataset and issuing unit; obtain documented approval, version/effective date and update cadence, then validate coverage and topology for all 57 commands and five divisions.
2. Check staging geospatial capability (including PostGIS availability) and prepare a controlled, versioned boundary import; do not fabricate missing polygons.
3. Implement GPS and landmark capture, the provisional pilot accuracy bands, restricted pending-location intake and append-only attribution history on staging.
4. Implement the recommended Operations review workflow: Command Operations → Divisional Operations → State Operations, with GIS/boundary-custodian escalation. Keep actual appointments and grants inactive until formally designated.
5. Confirm the incident operational-department classification/routing rule and the handling of multi-department incidents.
6. Implement the private officer identity mapping and controlled provisioning service on staging.
7. Implement incident intake, attribution and promotion workflow on staging.
8. Add synthetic Auth users only through a trusted provisioning route, if the available staging tooling supports it safely.
9. Run identity, GPS/landmark, boundary, routing, RLS, API, Realtime and adversarial tests, including urgent offline/no-GPS submissions.
10. Only after passing, prepare a separately reviewed production promotion package; no production change occurs without separate approval.

## 9. Remaining dependencies and decisions

The owner has approved the recommended operating direction. The following implementation dependencies remain open and must not be assumed complete:
- Exact official Lagos State boundary dataset, issuing unit, approval owner, publication/effective date and update cadence; the State Surveyor-General's boundary/GIS function is the recommended first contact, not yet a verified dataset acquisition.
- Named Command, Divisional and State Operations reviewers and their formal delegated permissions; the escalation model is recommended, but individual appointments have not been supplied.
- Field validation and formal approval of the provisional GPS accuracy bands before production use.
- Whether an official/maintained landmark registry exists; until confirmed, capture descriptive landmark details and corroborate them during review.
- Whether the current routing algorithm can be retained as a suggestion-only candidate resolver or must be replaced.
- Which incident categories map to which operational department, including ambiguous/multi-department incidents.
- Whether the officer's reporter identity/contact details are visible to the receiving command by default or only to assigned reviewers.
- Whether incident submitters may amend a report before supervisor acceptance; default is no direct UPDATE.
- Whether incident intake can use a protected private table or must remain in public.incident with explicit quarantine policies.

No production data was read or copied. No Auth users were created. No staging schema migration or RLS policy was applied. No production change or deployment is authorized.
