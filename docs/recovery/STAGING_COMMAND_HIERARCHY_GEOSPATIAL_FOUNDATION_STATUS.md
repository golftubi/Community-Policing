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

## Not yet done

- No Division or Command directory rows seeded.
- No department registry or department values seeded.
- No verified boundary polygons imported.
- No point-in-polygon routing enabled.
- No Station table or legacy station columns dropped.
- No application deployment or frontend migration performed.
- No production changes.

## Next sequence

1. Refactor application UI and data access to remove Station as an operational entity and replace it with Command selection/ownership.
2. Add the canonical department registry after the organisational department list is confirmed.
3. Seed the five Divisions and reconciled 20 LGA / 37 LCDA Commands with stable codes and parent relationships.
4. Rework authorization helpers, profile assignment RPC and RLS to implement the six approved Overwatch/department combinations plus restricted field-officer access.
5. Add positive and negative cross-division, cross-command and cross-department tests.
6. Import only authoritative verified police boundary polygons; validate geometry, completeness, overlap and topology before activation.
7. Implement and test point-in-polygon routing, written-address corroboration and GPS accuracy handling.
8. Only after application code and all references have moved, plan the retirement of the legacy Station table and station columns.

No production deployment, data change, or launch is authorized by this staging work.
