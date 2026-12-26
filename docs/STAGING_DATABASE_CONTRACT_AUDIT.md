# Community Policing — Staging Database Contract Audit

**Scope:** recovered Vite/React deployment source on `qa/staging-recovery`; isolated Supabase project `lyehnkjstbdvpkikvgfm` only.  
**Audit status:** source-derived contract in progress; no schema DDL or application data has been applied to staging.

## Environment boundary

- Production project and production deployment are out of scope.
- Do not push to `main`, deploy this QA branch, or use production credentials.
- Staging was verified `ACTIVE_HEALTHY` (PostgreSQL 17.12) with zero application tables, zero migrations, zero public RLS policies, and zero Edge Functions at the time of inspection.
- The recovered files are deployed application source, not the original development repository. Original migrations, database schema, triggers, seed data, server functions and tests were not recovered.

## Database objects referenced by the recovered frontend

The frontend references these 23 tables:

`profiles`, `officer`, `division`, `command`, `station`, `audit_log`, `case`, `case_note`, `evidence`, `incident`, `patrol_assignment`, `vehicle`, `suspect`, `watchlist`, `surveillance_record`, `informant`, `notification`, `occurrence_book`, `plate_scan`, `camera`, `body_cam_recording`, `drone`, `drone_mission`.

The frontend invokes these RPCs:

- `verify_occurrence_book_chain()`
- `upsert_push_subscription(p_endpoint, p_p256dh, p_auth, p_platform, p_user_agent)`
- `get_push_public_key()`
- `remove_push_subscription(p_endpoint)`
- `send_test_push()`

Realtime: listens for INSERT events on `public.notification`, filtered by the signed-in user's `user_id`.

No direct Supabase Storage API operations were found. The app stores URL-like values such as `file_url`, `photo_url`, and `recording_url`; storage bucket ownership, privacy and signed-URL behavior remain unverified.

## Confirmed source-level field contract (partial)

### Identity and administration
- `profiles`: `id`, `email`, `full_name`, `role`, `police_role`, `department`, `org_level`, `division_id`, `division_name`, `command_id`, `command_name`, `access_scope`, `read_only`.
- `officer`: `id`, `rank`, `lnsc_role`, `department`, `org_level`, `division_id`, `division_name`, `command_id`, `command_name`, `station`, `lga`, `status`.
- `division`: `id`, `name`, `code`, `status`, `officer_count`, `divisional_commander_name`, `lgas_covered`.
- `command`: `id`, `name`, `type`, `division_id`, `division_name`, `officer_count`, `status`.
- `station`: referenced by name in the app; complete field contract not yet recovered.
- `audit_log`: read fields `id`, `action`, `actor_name`, `entity`, `details`, `severity`, `created_at`. No frontend insert/update/delete was found; server-side audit mechanism is unknown.

### Incidents, cases and dispatch
- `incident` insert fields observed: `title`, `type`, `priority`, `department`, `description`, `location`, `lga`, `state`, `incident_date`, `reporter_name`, `reporter_phone`, `assigned_officer_name`, `suspect_info`, `victims`, `weapon_involved`, `fatalities`, `injuries`, `status`, `source`, `created_by`, `latitude`, `longitude`, `gps_accuracy_m`. Other selected/updated fields include `case_ref`, `gps_captured`, `routing_method`, `routing_confirmed`, `routing_note`, `assigned_officer_id`, `created_at`.
- `case` insert fields observed: `title`, `classification`, `priority`, `clearance_level`, `open_date`, `lead_officer_name`, `summary`, `status`, `department`, `created_by`; selected fields include `case_ref`, `id`.
- `case_note` insert fields: `case_id`, `case_ref`, `note`, `entry_type`; read fields include `id`, `author_name`, `created_at`.
- `evidence` insert fields: `case_id`, `case_ref`, `title`, `type`, `file_url`, `disposition`; read fields include `id`, `collected_date`, `created_at`.
- `patrol_assignment` insert fields: `incident_id`, `incident_title`, `vehicle_id`, `vehicle_registration`, `lead_officer_id`, `lead_officer_name`, `status`, `priority`, `dispatch_location`, `notes`, `dispatched_at`.
- `vehicle`: observed fields include `id`, `registration`, `type`, `status`, `flagged`, `flag_reason`.

### Intelligence and surveillance
- `suspect`: observed `id`, `suspect_ref`, `full_name`, `aliases`, `threat_level`, `status`, `known_offenses`, `last_known_location`, `photo_url`.
- `watchlist`: observed `id`, `watchlist_type`, `label`, `reason`, `threat_level`, `status`, `date_added`.
- `surveillance_record`: observed `id`, `title`, `surveillance_type`, `subject`, `location`, `date_conducted`, `findings`, `status`.
- `informant`: observed `id`, `informant_code`, `alias`, `handler_officer_name`, `reliability_rating`, `risk_level`, `status`, `created_at`.
- `plate_scan`: observed `id`, `plate_number`, `scan_location`, `status`, `alert_reason`, `scanned_at`.
- `camera`: insert fields `name`, `code`, `location`, `lga`, `status`; read fields include `id`.
- `body_cam_recording`: insert fields `officer_name`, `shift_date`, `location`, `duration`, `recording_url`, `status`; read fields include `id`.
- `drone`: insert fields `name`, `serial`, `model`, `location`; read fields include `id`, `status`, `battery_level`, `assigned_pilot`.
- `drone_mission`: observed `id`, `mission_ref`, `drone_name`, `purpose`, `area`, `status`, `created_at`.

### Notifications and Occurrence Book
- `notification`: observed `id`, `user_id`, `title`, `message`, `link`, `read`, `is_emergency_broadcast`, `created_at`; client update currently sets `read = true`.
- `occurrence_book`: insert fields `entry_type`, `officer_name`, `station_name`, `narrative`; read fields `id`, `entry_number`, `entry_hash`, `occurred_at`.

## Authorization and integrity findings

1. The app's role and navigation checks run in React. They are not a security boundary; RLS and database constraints must enforce every access decision.
2. The profile editor directly updates privilege-bearing fields (`role`, `access_scope`, organisational scope, `read_only`). This is unsafe unless the database blocks self-promotion and routes privilege changes through a trusted, tightly restricted administrative path.
3. The UI offers `role = user/admin`; the separate `police_role` display labels include Super Admin, Admin, Operations, Intelligence, Patrol Officer and Read-only Auditor. Do not conflate these fields or infer backend roles from the UI permission matrix.
4. `read_only` is not enforced consistently in the frontend. Database permissions must prevent writes for read-only users, with a narrow exception for a user's own notification read-state if that behavior is retained.
5. The occurrence book needs server-generated sequence/hash values and append-only behavior. The client must not control chain order or hashes.
6. Dispatch currently inserts a patrol assignment, then updates the incident and vehicle in separate client requests. Partial failure can leave inconsistent state. Replace with one transactional database function or server-side workflow and verify every result.
7. No profile provisioning flow was found in the recovered frontend. Auth user creation and profile bootstrap remain unknown.
8. No frontend audit-log writer was found. Audit capture must be implemented and verified server-side before operational use.
9. The facial-recognition and camera-detection screens explicitly state that no actual matching model, live camera feed, OCR or detection model is connected; they are manual/placeholder workflows, not operational biometric or video analytics.

## Supabase platform compatibility note

Supabase's 2026 breaking change makes newly created `public` tables opt-in for Data API exposure. Any migration that creates tables for this `supabase-js` client must explicitly grant only the required privileges, enable RLS, and add least-privilege policies. A grant alone is not authorization. See: https://supabase.com/changelog/45329-breaking-change-tables-not-exposed-to-data-and-graphql-api-automatically

## Outstanding before schema implementation

- Recover full contracts for all tables (including omitted fields, constraints, defaults, enum domains and foreign keys) from the original source/schema if available.
- Finish source inspection of the remaining CRUD paths, especially `station`, `vehicle`, `patrol_assignment`, profile provisioning, audit, and push RPC behavior.
- Decide and document the organisational scope inheritance model (State → Division → Command; full/department/officer) and role/action matrix.
- Confirm the intended evidence and recording storage model; do not make sensitive media public.
- Design migrations and RLS tests only after the above contracts are confirmed. No production changes.
