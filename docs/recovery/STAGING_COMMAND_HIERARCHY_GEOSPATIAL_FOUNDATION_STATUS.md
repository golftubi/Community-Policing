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
- No staging app deployment was initiated.
- Production was not accessed or changed.

## Not yet done

- No Division or Command directory rows seeded.
- No department registry or department values seeded.
- No verified boundary polygons imported.
- No point-in-polygon routing enabled.
- No Station table or legacy station columns dropped.
- No staging application deployment or browser UI acceptance performed; source changes are committed but not yet built or deployed.
- No production changes.

## Next sequence

1. Complete a source-wide Station-reference audit, run the frontend build, and perform staging UI acceptance for the Command-only refactor.
2. Add the canonical department registry after the organisational department list is confirmed.
3. Seed the five Divisions and reconciled 20 LGA / 37 LCDA Commands with stable codes and parent relationships.
4. Rework authorization helpers, profile assignment RPC and RLS to implement the six approved Overwatch/department combinations plus restricted field-officer access.
5. Add positive and negative cross-division, cross-command and cross-department tests.
6. Import only authoritative verified police boundary polygons; validate geometry, completeness, overlap and topology before activation.
7. Implement and test point-in-polygon routing, written-address corroboration and GPS accuracy handling.
8. Only after application code and all references have moved, plan the retirement of the legacy Station table and station columns.

No production deployment, data change, or launch is authorized by this staging work.
