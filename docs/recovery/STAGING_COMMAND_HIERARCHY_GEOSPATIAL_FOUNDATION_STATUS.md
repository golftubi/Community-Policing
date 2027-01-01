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
- Updated the hash-chain insert trigger to include Command ID and name in each new entry hash.

#### 4. `20270101121500_staging_occurrence_book_command_hash_verifier`

- Updated `verify_occurrence_book_chain()` to calculate the new Command-aware hash format.

#### 5. `20270101130000_staging_command_scope_rls_hardening`

- Updated `private.in_org_scope()` so Division scope includes only Commands in that Division.
- Command scope includes the assigned Command and its direct child LCDA Commands; an LCDA Command does not inherit its parent LGA or sibling Commands.
- Updated incident and case SELECT, INSERT and UPDATE policies to enforce geographic scope for full and department access.
- Department-scoped access remains restricted to the profile's own department and geographic scope.
- Field-officer incident/case access is restricted to own-created records and Command-level profiles and their Command hierarchy.
- UPDATE policies retain both `USING` and `WITH CHECK` geographic predicates to prevent moving records outside the caller's scope.

#### 6. `20270101133000_staging_occurrence_book_geographic_rls`

- Retained the existing Operations/Intelligence module gate for Occurrence Book access.
- Added full-scope geographic checks and department-scope matching.
- Occurrence Book reads and inserts resolve the entry's Command and enforce State/Division/Command scope, including LGA-to-LCDA inheritance.

#### 7. `20270101140000_staging_parade_department_authority`

- Added Parade to the audited profile-access RPC's allowed department values.
- Added State, Division and Command Parade HOD authority labels.

#### 8. `20270101143000_staging_department_resource_scope_rls`

- Added `private.can_access_scoped_department_resource()` for resources that contain department, Division and Command ownership.
- Full Overwatch access is geographic-scope limited and may span departments.
- Department Overwatch access requires exact department match and geographic-scope match.
- Read-only users cannot write; deletes remain administrator-only.
- Applied the policy model to body-camera recordings, drone missions, informants, reward points, surveillance records, suspects and watchlists.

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

#### 11. `20270101160000_staging_patrol_assignment_scope`

- Added Division, Command and department ownership to patrol assignments.
- Added a trigger that derives assignment ownership from its source incident; callers cannot choose or override those fields.
- The trigger rejects incidents without a verified Division, Command and approved department classification.
- Replaced broad Operations-role `ALL` access with explicit scoped SELECT, INSERT and UPDATE policies. Deletes remain administrator-only.

#### 12. `20270101170000_staging_case_child_resource_rls`

- Replaced role-only `case_note` and `evidence` policies with parent-case authorization.
- Notes and evidence inherit the parent case's department, Division and Command scope for SELECT, INSERT and UPDATE.
- Updates retain both `USING` and `WITH CHECK`; deletion remains administrator-only.

#### 13. `20270101180000_staging_incident_case_department_validation`

- Added department-value checks to incidents and cases for Admin, Intelligence, Operations, Provost and Parade.
- Full Overwatch and department-scoped incident/case policies now use the shared department + geographic scope helper.
- Field-officer incident/case access remains restricted to the officer's own records, matching department and Command scope.

#### 14. `20270101190000_staging_lock_unscoped_legacy_resources`

- Restricted the unscoped `public.link` relationship table to administrators because it has no department/Division/Command ownership and no current frontend usage. It remains locked until an Intelligence relationship model is implemented.

#### 15. `20270101193000_staging_provost_department_authority`

- Reconciled Provost with the audited profile-access RPC allowlists: `Provost`, `State Head - Provost`, `Division HOD - Provost` and `Command HOD - Provost`.
- Rollback-only profile RPC test successfully assigned State-level Provost authority and Command-level Parade authority; both changes rolled back.

#### 16. `20270101200000_staging_officer_command_role_constraint`

- Replaced the officer `lnsc_role` CHECK constraint to remove the obsolete `Station Officer` value and accept `Command Officer`.
- Added the five-department State, Division and Command HOD labels, including Provost and Parade.
- No officer rows existed when this constraint was changed.

#### 17. `20270101122843_staging_remove_legacy_station_schema`

- Applied to staging after explicit project-owner approval.
- Preflight confirmed that `public.station` and all affected tables had zero rows.
- Dropped `public.station` with RESTRICT (no CASCADE).
- Removed legacy Station columns: `command.station_id`, `division.headquarters_station_id`, `officer.station_id`, `officer.station`, `camera.station_id`, `occurrence_book.station_id`, `occurrence_book.station_name`, `plate_scan.station_id`, `vehicle.station_id` and `vehicle.assigned_station`.
- Post-migration verification confirmed the table and all listed legacy columns are absent. All seven affected operational tables remain present and empty.
- The migration file is committed on `qa/staging-recovery` at commit `811ef89a44432807e8be162b31bb52acbbfe2482`.

## Scope verification

- Rollback-only tests passed for LGA self + child-LCDA inclusion, sibling-LGA exclusion, cross-Division exclusion, LCDA self-only scope, Division scope and State scope.
- Rollback-only authenticated Occurrence Book test passed: an Operations LGA Command user could insert for its child LCDA and was denied a sibling LGA entry.
- Rollback-only Parade profile/resource tests passed for own-department and child-LCDA access, while denying Intelligence department data, sibling LGA data and department reassignment.
- Rollback-only patrol assignment test passed for own Command incident and denied sibling LGA assignment.
- Rollback-only Provost and Parade profile assignments through the audited RPC succeeded and rolled back.
- Case child-resource policy catalog was inspected, but a functional rollback-only test was not completed; do not count it as passed.
- All synthetic test writes were rolled back; no officer identities or provisioners were created.

## Resource assignment UI

- Added reusable `ResourceAssignmentFields` to require Department and Command ownership when creating managed resources.
- Department-scoped users inherit their own department; full Overwatch users choose among the five approved departments.
- Command selectors are constrained by State, Division or Command scope. An LGA Command may assign to itself or its child LCDA Commands; an LCDA Command is restricted to itself.
- App loads full profile scope and passes it to Dispatch, Intelligence and Surveillance modules.
- Intelligence create forms (Suspects, Watchlist, Surveillance Records) and Surveillance create forms (ANPR scans, Cameras, Body Camera Evidence and Drones) submit department, Division and Command ownership.
- Field-officer scope remains excluded from department-managed resource creation.
- Incident reporting presents the five approved departments to full-scope Overwatch users and locks department-scoped users to their own department. Field officers are fixed to Operations for intake.
- Case registration requires Department and Command assignment through the shared scope component; case forms inherit the caller's department where applicable.

## Remaining RLS inventory and security findings

- `command` and `division` remain readable by authenticated users as non-sensitive directory data; writes are administrator-only.
- `notification` and `push_subscription` remain user-bound; `audit_log`, `push_delivery_log` and `citizen_account` remain administrator-only.
- `profiles` remains self/admin readable; profile authority changes remain through the audited RPC.
- `officer_credential`, `push_config` and `suspect_case` have RLS enabled and no anon/authenticated table privileges; they remain inaccessible directly through the Data API.
- `public.link` remains administrator-only pending a properly scoped replacement.
- Leaked-password protection remains disabled in staging and is still a security release blocker.
- Ten SECURITY DEFINER advisor warnings require individual review; do not blanket-revoke intentionally guarded RPCs.
- Additional RLS performance and unused-index findings remain for separate workload-informed review.

## Geospatial status

- PostGIS is installed in staging only.
- No Divisions, Commands, boundary datasets or geometries have been seeded.
- The 57-feature GeoJSON directory manifest is a template with null geometries, not operational polygons.
- No active geofence routing exists. Incident routing still requires replacement of centroid/address matching with validated point-in-polygon routing, address corroboration and GPS accuracy handling.
- Authoritative boundary provenance, completeness, validity, topology and overlap checks are outstanding.

## Preview/build status

- The latest previously READY staging preview at `https://community-policing-staging-9kgrtvx4a-golf90002000-7945.vercel.app` is stale relative to subsequent source changes. Do not use it for final UI acceptance.
- A fresh build of the latest branch changes has not yet been confirmed.
- Browser acceptance of the current Admin Edit Access, resource assignment, Incident and Case forms remains outstanding.
- No production changes or deployment have been authorized or performed.

## Next sequence

1. Complete a source-wide scan for remaining hardcoded department lists and active-code legacy Station references.
2. Build a fresh staging preview from the latest `qa/staging-recovery` branch and complete browser acceptance.
3. Audit remaining operational tables (especially officer roster, additional case/operation tables and citizen-submitted intake) for geographic and department isolation.
4. Reconcile the official current 20 LGA / 37 LCDA names and Division mapping before seeding the five Divisions and 57 Commands.
5. Complete role-by-role positive/negative tests for State, Division, LGA Command, LCDA Command, all five departments and field officers.
6. Resolve leaked-password protection and review remaining SECURITY DEFINER RPC warnings individually.
7. Import only authoritative verified police boundary polygons; validate geometry, completeness, overlap and topology before activation.
8. Implement and test point-in-polygon routing, written-address corroboration and GPS accuracy handling.

No production deployment, data change, push configuration change, officer provisioning or launch is authorized by this staging work.


## Follow-up source audit and preview status (2027-01-01)

- Active application files inspected include App, Admin, Officers, Incidents, CaseFiles, ResourceAssignmentFields, Intelligence, Surveillance, Dispatch and OccurrenceBook.
- No active Station/station_id/station_name/assigned_station/StationsTab references were found in the inspected files.
- The Officers department filter initially exposed only Admin, Operations and Intelligence, omitting the approved Provost and Parade departments. Corrected it to expose all five departments in commit `b3a3757f8106d8797dfd25f9115ecbc91f4b6d18`.
- Admin role selectors and resource assignment selectors include the five approved departments; Incident form department options also include all five.
- The staging retirement migration is stored in the application's migration directory at `src/supabase/migrations/20270101122843_staging_remove_legacy_station_schema.sql`. A duplicate copy briefly created outside the app root was removed; the canonical in-app migration remains committed.
- Vercel's staging Git integration has a preview build in progress for an earlier branch commit (`997385fcaaf7d50457bbb0ceb4c8c2b3f18331ba`). It does not include the subsequent Officers filter fix.
- A manual fresh preview deployment request was rejected by Vercel with HTTP 402: the free daily API deployment limit (more than 100 deployments) has been reached; retry window reported as 24 hours. No billing or plan changes were made.
- The currently visible build is not an acceptance candidate until a READY deployment is confirmed for the latest branch commit, including the Officers filter fix.
