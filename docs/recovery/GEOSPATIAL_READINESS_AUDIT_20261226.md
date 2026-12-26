# Geospatial Readiness Audit — Community Policing Staging

**Date:** 26 December 2026  
**Branch:** `qa/staging-recovery`  
**Environment inspected:** Supabase project `community-policing-staging` (`lyehnkjstbdvpkikvgfm`)  
**Audit mode:** Read-only catalog/schema inspection and public-source due diligence  
**Production:** Not accessed or changed

## 1. Executive result

**Status: NOT READY for geographic authorization.**

The isolated staging project is `ACTIVE_HEALTHY` on PostgreSQL 17.12. The database supports a future PostGIS-based implementation in principle because PostGIS 3.3.7 is available in the extension catalogue. However, PostGIS is **not installed**.

The current schema contains numeric GPS latitude/longitude fields and a few command centroid fields, but no spatial geometry columns, verified command/division polygons, landmark registry, spatial indexes, boundary version registry or geographic review queue. No geospatial DDL, extension installation, data import or application-row write was performed.

## 2. Verified staging findings

| Check | Result |
|---|---|
| Staging project health | ACTIVE_HEALTHY |
| PostgreSQL | 17.12.0.009 |
| PostGIS catalogue availability | Available, default version 3.3.7 |
| PostGIS installed | No |
| PostGIS topology/raster installed | No |
| Incident latitude/longitude | Numeric columns present |
| Incident GPS accuracy/captured metadata | Present |
| Command latitude/longitude | Numeric centroid fields present |
| Command centroid verification flag | Present |
| Division boundary geometry | Not present |
| Command boundary geometry | Not present |
| Spatial geometry/geography columns | None found in inspected public/private schemas |
| Spatial GiST indexes | None found |
| Boundary/geospatial/landmark tables | None found |
| Staging application rows | Zero; empty environment |

Relevant existing incident fields include `latitude`, `longitude`, `gps_captured`, `gps_accuracy_m`, `routing_method`, `routing_confirmed`, `routing_note`, `routed_distance_km`, `division_id`, `command_id`, and `address_command_id`. These are useful intake metadata but do not implement point-in-polygon verification.

The `command.latitude` and `command.longitude` values are centroids, not boundaries. Nearest-centroid logic must not grant geographic access.

## 3. Boundary-source due diligence

### 3.1 Lagos State authority

Lagos State Government material identifies the Office of the State Surveyor-General (OSSG) and its **Control Mapping and Boundary Directorate** and **Land Information System Support Unit/Geographical Information System (LISSU/GIS) Directorate** as relevant geospatial functions.

Official reference:
- Lagos State Government, “OSSG Inducts 28 Newly Recruited Surveyors” (17 October 2024): https://web1.lagosstate.gov.ng/news/Environment%20/view/672293061415802f263211e0

This establishes a credible government contact route, but does not itself publish or certify the exact 57-command boundary dataset required by this application.

### 3.2 Public datasets reviewed

- Humanitarian Data Exchange (HDX), Nigeria Subnational Administrative Boundaries (COD-AB): https://data.humdata.org/dataset/cod-ab-nga  
  Catalogued as a Nigeria-wide administrative dataset with Admin 1 states and Admin 2 LGAs, attributed to OSGOF, eHealth Africa and UN Cartographic Section and distributed through OCHA/HDX. It is useful as a cross-check for state and LGA coverage, but the catalogue describes the Admin 2 level as the 774 LGAs. It does **not** establish the authoritative 37 Lagos LCDAs or the five operational division polygons required here. The catalogue also records historical boundary creation dates, so recency and legal/operational suitability must be confirmed.
- Lagos State e-government Land Administration Portal: https://landonline.lagosstate.gov.ng/  
  This is a land-administration/property-search portal with GIS-related land information. The public page does not establish that it provides downloadable, approved 20-LGA/37-LCDA operational boundary polygons.
- Public ArcGIS layer titled “Lagos Local Government Areas”: https://services2.arcgis.com/I9cUOJUZvdGAJncI/ArcGIS/rest/services/01___Lagos_State_Study_Area_WFL1/FeatureServer/1  
  The layer exposes polygon geometry and is a possible visual/comparison reference, but its page does not establish Lagos OSSG approval or coverage of all 37 LCDAs and five divisions. Do not use it for authorization without provenance and approval.
- Older openAFRICA Lagos administrative boundary metadata: https://open.africa/en/dataset/lagos-local-government-administrative-boundaries  
  Metadata is dated 2019 and does not provide sufficient evidence of current State approval or the complete 57-LCDA hierarchy.

**Decision:** Do not import any of these public resources as the authoritative authorization dataset yet. Request the current, approved digital boundary package directly from the Lagos State OSSG/LISSU-GIS and Control Mapping and Boundary functions. Obtain written confirmation of its authority, coverage, coordinate reference system, effective date, permitted use, update cadence and any legal/administrative caveats.

## 4. Required official data package

Request, at minimum:

1. Lagos State outer administrative boundary.
2. All 20 LGA polygons.
3. All 37 LCDA polygons, with official identifiers and parent LGA relationships where applicable.
4. Five division polygons or an approved command-to-division mapping sufficient to construct and validate the divisions.
5. Official command-to-LCDA/LGA and command-to-division mapping for all 57 commands.
6. Feature names, unique official codes, source metadata, coordinate reference system and topology/quality notes.
7. Dataset version, issue/publication date, effective date, approval authority, update cadence and change history.
8. Written permission/conditions for operational use in a security reporting system.

If official division polygons are not maintained, obtain written State-approved command membership mappings and have the division geometry derived only from approved component polygons, with the derivation process documented and approved.

## 5. Recommended staging geospatial architecture

Subject to a separate implementation approval:

- Install PostGIS in **staging only**, using the Supabase-supported extension mechanism and a migration tracked in `supabase/migrations`.
- Store source boundary files and metadata as immutable, versioned artifacts; record a cryptographic digest and approval provenance.
- Use a private, non-client-exposed schema for boundary datasets and geometry tables.
- Use polygon/multipolygon geometry with an explicitly declared source SRID; transform to a suitable metric CRS for distance/accuracy calculations. Preserve source coordinates and metadata.
- Validate geometry validity, empty geometries, duplicate identifiers, overlaps, gaps, multipart features, coordinate ranges, state containment, and exact 57-command/five-division coverage before activation.
- Add spatial GiST indexes and deterministic point-in-polygon resolution.
- Model GPS uncertainty: a point close to a boundary or whose accuracy radius intersects multiple command polygons is unresolved, even if its centre point falls inside one polygon.
- Keep landmarks as corroborating evidence; do not allow a landmark name or nearest station/centroid to override approved polygons.
- Store boundary dataset version and confirmation provenance on every incident attribution; never silently recalculate historical assignments after a boundary update.
- Keep pending/conflicting locations in a restricted review workflow; no null-scope/global visibility fallback.
- Do not grant ordinary officers direct access to boundary administration or review tables.

## 6. GPS pilot thresholds

The previously approved design proposal remains a **staging pilot hypothesis**, not a production standard:

- 0–15 m: high-confidence candidate only when polygon resolution is unambiguous and corroboration checks pass.
- Above 15 m through 50 m: provisional; require additional corroboration.
- Above 50 m, missing accuracy, boundary uncertainty, spoofing indicators or conflicting landmark/address: restricted manual review.

Field validation must use representative Android devices, indoor/outdoor conditions, dense urban streets, waterfronts, boundary roads and weak-connectivity scenarios. No threshold alone may authorize a disputed location.

## 7. Implementation blockers

1. Official OSSG-issued/approved 57-command boundary package not yet obtained.
2. Exact official identifiers and parent relationships for the 37 LCDAs and five divisions not yet validated against that package.
3. Written dataset approval, licence/operational permission and update cadence not yet obtained.
4. PostGIS not yet installed in staging.
5. No geometry tables, spatial indexes, version registry or boundary validation pipeline.
6. No restricted location-review workflow or formally appointed reviewers.
7. GPS accuracy thresholds and landmark registry availability remain subject to field validation/confirmation.

## 8. Next actions

1. Prepare a formal data request to the Lagos State OSSG, addressed to the Control Mapping and Boundary Directorate and LISSU/GIS Directorate, requesting the package in Section 4.
2. In parallel, retain HDX COD-AB and the public ArcGIS layer only as comparison references; do not treat either as the authorization source.
3. When the official package is received, inspect it offline, record provenance/hash, validate coverage/topology and reconcile exactly 57 commands and five divisions.
4. Produce a staging-only PostGIS migration and import plan for review.
5. Obtain separate approval before installing PostGIS or applying any staging DDL/import.
6. Implement synthetic geographic tests only after approved polygons are loaded into isolated staging.

## 9. Change and safety record

- Read-only Supabase project/catalog inspection only.
- No production Supabase project queried.
- No application rows or Auth users read or copied.
- No staging DDL/DML, PostGIS installation, boundary import, account creation, RLS change or deployment.
- No paid service or external resource purchased.
- This report documents readiness and blockers; it is not a declaration of geographic authorization readiness.
