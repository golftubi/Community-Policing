# Staging Remediation Progress — Command Hierarchy and Geospatial Foundation

Date: 2027-01-01
Environment: Supabase staging project `lyehnkjstbdvpkikvgfm`
Git branch: `qa/staging-recovery`
Production: untouched

## Approved authority hierarchy

The approved model has three geographic levels, each with a full Overwatch authority and a department-scoped authority:
- State Overwatch / State Departments
- Divisional Overwatch / Divisional Departments
- Command Overwatch / Command Departments

Department scope is nested within the geographic tier. Field-officer access remains a separate, restricted operational class. Rank does not grant application permissions.

Command is the sole operational geographic entity below Division. LGA and LCDA are distinct Command records. Each LCDA has a parent LGA Command and must belong to the same Division.

## Staging migrations applied

### 1. `20270101092518_staging_command_hierarchy_and_geospatial_foundation`

- Enabled PostGIS 3.3.7 in the dedicated `extensions` schema.
- Added `public.command.parent_command_id`.
- Made `command.division_id` mandatory.
- Added Division FK and same-Division parent Command FK.
- Added self-parent prevention.
- Added a trigger enforcing that LGAs have no parent and LCDAs reference an LGA Command in the same Division.
- Created private `boundary_dataset` registry with source provenance, checksum, version, validation/approval state and effective dates.
- Created private `command_boundary` with non-null MultiPolygon/4326 geometry, validity checks and a GiST spatial index.
- Enabled RLS on both private geospatial tables and revoked all table access from PUBLIC, anon and authenticated.

### 2. `20270101092549_staging_command_hierarchy_fk_indexes`

- Added indexes for Command-to-Division and LCDA-parent lookup foreign keys.

## Verification

- PostGIS installed and resolves from `extensions`, version 3.3.7.
- Both private geospatial tables exist with RLS enabled.
- Authenticated users have no SELECT table privilege on either private geospatial table.
- Command parent relationship constraints and trigger exist.
- Positive test: a temporary LGA and child LCDA were accepted.
- Negative test: an LCDA was rejected when assigned another LCDA as its parent.
- Temporary QA records were deleted; verification returned zero remaining test Commands.
- The directory remains empty: 0 Divisions, 0 Commands, 0 datasets and 0 boundary geometries.
- `public.station` remains present intentionally while application and data references are migrated. No Station data was deleted.
- No production project or deployment was accessed or changed.

## Advisor results and outstanding findings

- The two new Command FK indexes removed the corresponding unindexed-FK findings; remaining unindexed-FK findings are pre-existing.
- Private geospatial tables appear in the advisor's RLS-enabled/no-policy informational finding. This is intentional: they are in the private schema, have RLS enabled and no Data API grants. Do not add authenticated policies merely to silence the advisor.
- Existing SECURITY DEFINER RPC warnings remain and require separate function-by-function review; do not blanket-revoke or weaken these identity lifecycle functions.
- Leaked-password protection remains disabled in staging and is still a security release blocker.
- Existing RLS performance and unused-index findings remain for separate workload-informed review.

## Command-only application and ledger remediation (2027-01-01)

### Source changes committed to `qa/staging-recovery`

- Replaced the Admin `Stations` tab with a `Commands` directory.
- The Admin directory reads Command, type, parent LGA, Division, officer count and status.
- Officer roster filters and displayed deployment location now use `command_name`.
- Add/Deploy Officer UI no longer collects or writes the legacy station field.
- Renamed the old `Station Officer` application role label to `Command Officer`.
- Updated the navigation description and Surveillance example text to use Command terminology.
- Reworked the Occurrence Book form and listing to use a required Command selection and `command_name`.

### Staging migrations applied

#### 3. `20270101120000_staging_occurrence_book_command_binding`

- Added `occurrence_book.command_id` with an FK to `public.command`.
- Added `occurrence_book.command_name` as a canonical snapshot populated by the insert trigger.
- Added an index on `command_id`.
- New ledger inserts must include a valid Command.
- Retained legacy `station_id` and `station_name` columns; no legacy data was deleted.
- Updated the hash-chain insert trigger to include Command ID and name in each new entry hash.

#### 4. `20270101121500_staging_occurrence_book_command_hash_verifier`

- Updated `verify_occurrence_book_chain()` to calculate the new Command-aware hash format.

### Verification

- Rollback-only synthetic test inserted a temporary Division, LGA Command and Occurrence Book entry.
- The trigger populated the canonical Command name and generated the expected Command-aware hash.
- The integrity verifier accepted the test chain.
- Transaction rolled back. Current counts remain 0 Divisions, 0 Commands, 0 Occurrence Book entries and 0 legacy Station rows.
- At this point no staging app deployment had yet been initiated; later preview build status is recorded below.
- Production was not changed.

#### 5. `20270101130000_staging_command_scope_rls_hardening`

- Updated `private.in_org_scope()` so Division scope includes only Commands in that Division.
- Command scope now includes the assigned Command and its direct child LCDA Commands; an LCDA Command does not inherit its parent LGA or sibling Commands.
- Updated incident and case SELECT, INSERT and UPDATE policies to enforce geographic scope for full and department access.
- Department-scoped access remains restricted to the profile's own department and geographic scope.
- Field-officer incident/case access is restricted to own-created records, Command-level profiles and their Command hierarchy.
- UPDATE policies retain both `USING` and `WITH CHECK` geographic predicates to prevent moving records outside the caller's scope.

### Scope verification

- Rollback-only synthetic test covered LGA self + child-LCDA inclusion, sibling-LGA exclusion, cross-Division exclusion, LCDA self-only scope, Division scope and State scope.
- All assertions passed; transaction rolled back and no test profile changes or directory records persisted.
- The existing synthetic staging identity used for the test was not appointed as a provisioner and its profile changes were rolled back.
- Re-inspection confirms the incident INSERT policy now includes geographic checks for full and department scopes; case INSERT/SELECT/UPDATE and incident SELECT/UPDATE retain their scope checks.

### Remaining legacy database references

- Source-wide audit of all 20 application JS/JSX/TS/TSX files under `src/src/` found no remaining `station`, `station_id`, `station_name`, `assigned_station` or `StationsTab` references.
- The database still contains legacy station columns in `camera`, `command`, `division`, `officer`, `plate_scan`, `occurrence_book` and `vehicle`, plus the empty `public.station` table.
- These columns/tables are retained pending a dependency and data-preservation migration. Counts for `station`, `officer`, `camera`, `plate_scan`, `vehicle`, `occurrence_book`, `command` and `division` are currently zero in staging.
- No legacy columns or tables were dropped. `vehicle` now has canonical `division_id`, `command_id` and `department` fields, but legacy `station_id` remains pending downstream dependency migration.

#### 6. `20270101133000_staging_occurrence_book_geographic_rls`

- Retained the existing Operations/Intelligence module gate for Occurrence Book access.
- Added full-scope geographic checks and department-scope matching (`department` must match the Operations/Intelligence module role).
- Occurrence Book reads and inserts now resolve the entry's Command and enforce State/Division/Command scope, including LGA-to-LCDA inheritance.

### Occurrence Book RLS verification

- Rollback-only authenticated-role test: an Operations department user at an LGA Command could insert an entry for its child LCDA.
- The same user was denied when attempting an entry for a sibling LGA Command.
- Test transaction rolled back; no ledger entries or synthetic directory rows persisted.

### Wider operational-resource RLS audit

- The initial audit found missing geographic predicates across operational resources; subsequent migrations 8–10 below remediate the resources whose department and geographic ownership can be represented.
- Remaining work is to audit additional resources (including patrol assignments, officer roster and other operational tables) for the same geographic/department invariant.
- `command` and `division` directory SELECT remain available to authenticated users by design; write access remains admin-only.

#### 7. `20270101140000_staging_parade_department_authority`

- Added Parade to the audited profile-access RPC's allowed department values.
- Added `State Head - Parade`, `Division HOD - Parade` and `Command HOD - Parade` authority labels.
- The RPC continues to require an administrator, a non-self target, a reason, valid geographic assignment and an audit event.

#### 8. `20270101143000_staging_department_resource_scope_rls`

- Added `private.can_access_scoped_department_resource()` for resources that already contain department, Division and Command ownership.
- Full Overwatch access is geographic-scope limited and may span departments.
- Department Overwatch access requires exact department match and geographic-scope match.
- Read-only users cannot write; deletes remain administrator-only.
- Applied the policy model to body-camera recordings, drone missions, informants, reward points, surveillance records, suspects and watchlists.
- Camera, drone master records and plate scans initially lacked a department field; migration 9 below adds it and applies the same scope policy. Vehicle is covered by migration 10.

### Parade and department-resource verification

- Rollback-only call through `public.update_profile_access()` successfully assigned the synthetic staging test identity to State-level Parade department access with `State Head - Parade`; the transaction rolled back.
- Rollback-only authenticated-role test confirmed Parade access to its own department resource and child LCDA, while denying Intelligence department data, sibling LGA data and attempts to change a Parade record into Intelligence.
- An initial test fixture was rejected by the existing Division-name CHECK constraint; the fixture was corrected to use the approved Ikeja Division value, and the complete test then passed.
- All test data and profile changes rolled back.

#### 9. `20270101150000_staging_classify_camera_drone_plate_scan`

- Added department classification to `camera`, `drone` and `plate_scan`.
- Added allowed-value checks for Admin, Intelligence, Operations, Provost and Parade, plus department/geographic indexes.
- Replaced role-only camera, drone and plate-scan policies with the shared department + Division + Command scope helper.
- Preserved administrator-only deletion.

#### 10. `20270101153000_staging_vehicle_command_department_scope`

- Added `vehicle.division_id`, `vehicle.command_id` and `vehicle.department`.
- Added Division and composite Command/Division foreign keys, department validation and scope indexes.
- Vehicle reads and updates now enforce the same geographic + department helper.
- Vehicle registration remains administrator-only and requires an explicit department, Division and Command assignment.
- Retained `vehicle.station_id` pending full legacy dependency migration.

### Resource assignment UI

- Added reusable `ResourceAssignmentFields` to require Department and Command ownership when creating managed resources.
- Department-scoped users inherit their own department; full Overwatch users choose among the five approved departments.
- Command selectors are constrained by State, Division or Command scope. An LGA Command may assign to itself or its child LCDA Commands; an LCDA Command is restricted to itself.
- App now loads full profile scope and passes it to Dispatch, Intelligence and Surveillance modules.
- Intelligence create forms (Suspects, Watchlist, Surveillance Records) and Surveillance create forms (ANPR scans, Cameras, Body Camera Evidence and Drones) submit department, Division and Command ownership.
- Field-officer scope remains excluded from department-managed resource creation.

### Latest verification

- Rollback-only Parade profile assignment through the public audited RPC succeeded and rolled back.
- Rollback-only authenticated test passed for Parade informant access: own department + child LCDA allowed; Intelligence department, sibling LGA and department reassignment denied.
- All 13 scoped operational resource tables currently contain zero rows in staging; no real resource data was modified.
- Policy catalog confirms one SELECT, INSERT, UPDATE and DELETE policy on each of the 12 operational resources checked (including patrol assignments) (body-camera recordings, camera, drone, drone missions, informant, plate scan, reward points, surveillance record, suspect, vehicle and watchlist).
- The synthetic provisioner test profile is unchanged after rollback; no provisioner appointment or identity creation occurred.

#### 11. `20270101160000_staging_patrol_assignment_scope`

- Added Division, Command and department ownership to patrol assignments.
- Added a trigger that derives assignment ownership from its source incident; callers cannot choose or override those fields.
- The trigger rejects incidents without a verified Division, Command and approved department classification.
- If a vehicle or lead officer is selected, the trigger verifies that asset/person is within the caller's scope; the lead officer must be in Operations and in the incident Division.
- Replaced broad Operations-role `ALL` access with explicit SELECT, INSERT and UPDATE policies for full Overwatch within geographic scope or Operations department access within its geographic scope. Deletes remain administrator-only.

### Patrol-assignment verification

- Rollback-only authenticated Operations Command test inserted a patrol assignment for an incident in its own LGA Command; the trigger populated Division, Command and department from the incident.
- The same Command user was denied a patrol assignment for a sibling LGA Command.
- The transaction rolled back; no incidents, patrol assignments or directory records persisted.

#### 12. `20270101170000_staging_case_child_resource_rls`

- Replaced role-only `case_note` and `evidence` policies with parent-case authorization.
- Notes and evidence inherit the parent case's department, Division and Command scope for SELECT, INSERT and UPDATE.
- Updates retain both `USING` and `WITH CHECK`; deletion remains administrator-only.

### Incident and case form alignment

- Incident reporting now presents the five approved departments to full-scope Overwatch users and locks department-scoped users to their own department. Field officers are fixed to Operations for intake.
- Case registration now requires Department and Command assignment through the shared scope component; case forms inherit the caller's department where applicable.
- App passes verified profile scope to Incident and Case modules.
- The `case_note` and `evidence` UI continues to attach records to an existing case; database policies now inherit that case's scope.

#### 13. `20270101180000_staging_incident_case_department_validation`

- Added department-value checks to incidents and cases for Admin, Intelligence, Operations, Provost and Parade.
- Full Overwatch and department-scoped incident/case policies now use the shared department + geographic scope helper.
- Field-officer incident/case access remains restricted to the officer's own records, matching department and Command scope.

#### 14. `20270101190000_staging_lock_unscoped_legacy_resources`

- Restricted the legacy `public.station` directory to administrators only; the table remains for safe dependency retirement and is not an operational entity.
- Restricted the unscoped `public.link` relationship table to administrators because it has no department/Division/Command ownership and no current frontend usage. It remains locked until an Intelligence relationship model is implemented.

#### 15. `20270101193000_staging_provost_department_authority`

- Reconciled Provost with the audited profile-access RPC allowlists: `Provost`, `State Head - Provost`, `Division HOD - Provost` and `Command HOD - Provost`.
- Rollback-only profile RPC test successfully assigned State-level Provost authority and Command-level Parade authority; both changes rolled back.

### Remaining RLS inventory

- `command` and `division` remain readable by authenticated users as non-sensitive directory data; writes are administrator-only.
- `notification` and `push_subscription` remain user-bound; `audit_log`, `push_delivery_log` and `citizen_account` remain administrator-only.
- `profiles` remains self/admin readable; profile authority changes remain through the audited RPC.
- `officer_credential`, `push_config` and `suspect_case` have RLS enabled and no anon/authenticated table privileges; they remain inaccessible directly through the Data API.
- `station` and `link` are now administrator-only pending their replacement/scoped implementation.

#### 16. `20270101200000_staging_officer_command_role_constraint`

- Replaced the officer `lnsc_role` CHECK constraint to remove the obsolete `Station Officer` value and accept `Command Officer`.
- Added the five-department State, Division and Command HOD labels, including Provost and Parade.
- No officer rows existed when this constraint was changed.

### Station dependency retirement preflight

- A complete application source scan found no Station identifiers in active app JS/JSX/TS/TSX. The only remaining source matches are in `docs/recovery/original-database.types.ts`, an archived original-schema snapshot.
- Database dependency inspection found no foreign keys referencing `public.station`, no functions, views, triggers or RLS policies containing Station references, and no Station-dependent indexes except legacy indexes on the station columns themselves.
- `public.station` and every table containing legacy station fields currently have zero rows.
- The `station` table is now administrator-only and all active UI uses Command.
- Legacy station columns and the empty table have **not** been dropped. Their retirement is the remaining destructive schema operation and requires explicit approval, even though the preflight found no live data or database dependencies.

## Not yet done

- No Division or Command directory rows seeded.
- The canonical department set for this staging implementation is Admin, Intelligence, Operations, Provost and Parade. These values are in the Admin selectors and validation allowlists; no standalone database department registry table or directory rows have been created.
- No verified boundary polygons imported.
- No point-in-polygon routing enabled.
- No Station table or legacy station columns dropped.
- A Git-connected preview deployment for `community-policing-staging` completed successfully (READY) from commit `0263fc0cccf4a4adeb8e0c64aba1dc03180c2e7f`; preview URL: `https://community-policing-staging-9kgrtvx4a-golf90002000-7945.vercel.app`. This is a preview build only. Vite emitted a non-blocking large-chunk warning (main JS bundle ~660 kB). **This preview is now behind the latest branch changes** (Incident and Case form alignment plus migrations 11–13); it must not be used as final UI acceptance until a fresh staging preview is built.
- A separate preview build associated with the production Vercel project failed with `vite build` exit code 127; it was a preview target, not a production deployment. The staging project preview itself reached READY.
- No production changes.

## Next sequence

1. Complete browser-based staging acceptance of the latest READY preview, including all Department/Command assignment forms and role-specific visibility.
2. Audit remaining operational tables (especially officer roster, additional case/operation tables and citizen-submitted intake) for geographic and department isolation.
3. Obtain approval to drop the empty legacy `public.station` table and remaining station columns after the completed dependency preflight; then apply and verify that retirement migration.
4. Seed the five Divisions and reconciled 20 LGA / 37 LCDA Commands with stable codes and parent relationships.
5. Complete role-by-role positive/negative tests for State, Division, LGA Command, LCDA Command, all five departments and field officers.
6. Resolve leaked-password protection and review remaining SECURITY DEFINER RPC warnings individually.
7. Import only authoritative verified police boundary polygons; validate geometry, completeness, overlap and topology before activation.
8. Implement and test point-in-polygon routing, written-address corroboration and GPS accuracy handling.

No production deployment, data change, or launch is authorized by this staging work.
