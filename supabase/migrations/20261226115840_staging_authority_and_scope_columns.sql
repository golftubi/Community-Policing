-- Community Policing staging only.
-- Migration: 20261226115840_staging_authority_and_scope_columns
-- Additive groundwork only. No profile authority assignments, RLS policy changes,
-- FK mappings for legacy records, Auth users, or production changes.

ALTER TABLE public.profiles
  ADD COLUMN authority_level text;

CREATE TABLE private.state_overwatch_registry (
  singleton_key boolean PRIMARY KEY DEFAULT true CHECK (singleton_key IS TRUE),
  user_id uuid NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE RESTRICT,
  assigned_at timestamptz NOT NULL DEFAULT now(),
  assigned_by uuid NULL,
  succession_reference text NULL
);

ALTER TABLE private.state_overwatch_registry ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE private.state_overwatch_registry FROM PUBLIC, anon, authenticated;

ALTER TABLE public.vehicle ADD COLUMN station_id uuid;
ALTER TABLE public.camera
  ADD COLUMN division_id uuid, ADD COLUMN command_id uuid, ADD COLUMN station_id uuid;
ALTER TABLE public.drone
  ADD COLUMN division_id uuid, ADD COLUMN command_id uuid, ADD COLUMN assigned_pilot_officer_id uuid;
ALTER TABLE public.drone_mission
  ADD COLUMN division_id uuid, ADD COLUMN command_id uuid, ADD COLUMN department text, ADD COLUMN pilot_officer_id uuid;
ALTER TABLE public.body_cam_recording
  ADD COLUMN division_id uuid, ADD COLUMN command_id uuid, ADD COLUMN department text, ADD COLUMN case_id uuid;
ALTER TABLE public.plate_scan
  ADD COLUMN division_id uuid, ADD COLUMN command_id uuid, ADD COLUMN scanned_by_officer_id uuid, ADD COLUMN station_id uuid;
ALTER TABLE public.surveillance_record
  ADD COLUMN case_id uuid, ADD COLUMN division_id uuid, ADD COLUMN command_id uuid, ADD COLUMN department text;
ALTER TABLE public.suspect
  ADD COLUMN division_id uuid, ADD COLUMN command_id uuid, ADD COLUMN department text, ADD COLUMN created_by uuid;
ALTER TABLE public.watchlist
  ADD COLUMN division_id uuid, ADD COLUMN command_id uuid, ADD COLUMN department text, ADD COLUMN case_id uuid, ADD COLUMN suspect_id uuid, ADD COLUMN created_by uuid;
ALTER TABLE public.informant
  ADD COLUMN division_id uuid, ADD COLUMN command_id uuid, ADD COLUMN department text, ADD COLUMN sensitivity_level text;
ALTER TABLE public.reward_points
  ADD COLUMN division_id uuid, ADD COLUMN command_id uuid, ADD COLUMN department text, ADD COLUMN awarded_by_user_id uuid, ADD COLUMN citizen_account_id uuid;
ALTER TABLE public.audit_log
  ADD COLUMN division_id uuid, ADD COLUMN command_id uuid, ADD COLUMN department text, ADD COLUMN scope_source text;
ALTER TABLE public.notification
  ADD COLUMN audience_level text, ADD COLUMN audience_division_id uuid, ADD COLUMN audience_command_id uuid, ADD COLUMN audience_department text, ADD COLUMN created_by uuid;

CREATE TABLE public.suspect_case (
  suspect_id uuid NOT NULL REFERENCES public.suspect(id) ON DELETE RESTRICT,
  case_id uuid NOT NULL REFERENCES public.case(id) ON DELETE RESTRICT,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT suspect_case_pkey PRIMARY KEY (suspect_id, case_id)
);
ALTER TABLE public.suspect_case ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.suspect_case FROM PUBLIC, anon, authenticated;

CREATE INDEX vehicle_station_id_idx ON public.vehicle(station_id);
CREATE INDEX camera_division_id_idx ON public.camera(division_id);
CREATE INDEX camera_command_id_idx ON public.camera(command_id);
CREATE INDEX camera_station_id_idx ON public.camera(station_id);
CREATE INDEX drone_division_id_idx ON public.drone(division_id);
CREATE INDEX drone_command_id_idx ON public.drone(command_id);
CREATE INDEX drone_assigned_pilot_officer_id_idx ON public.drone(assigned_pilot_officer_id);
CREATE INDEX drone_mission_division_id_idx ON public.drone_mission(division_id);
CREATE INDEX drone_mission_command_id_idx ON public.drone_mission(command_id);
CREATE INDEX drone_mission_pilot_officer_id_idx ON public.drone_mission(pilot_officer_id);
CREATE INDEX body_cam_recording_division_id_idx ON public.body_cam_recording(division_id);
CREATE INDEX body_cam_recording_command_id_idx ON public.body_cam_recording(command_id);
CREATE INDEX body_cam_recording_case_id_idx ON public.body_cam_recording(case_id);
CREATE INDEX plate_scan_division_id_idx ON public.plate_scan(division_id);
CREATE INDEX plate_scan_command_id_idx ON public.plate_scan(command_id);
CREATE INDEX plate_scan_scanned_by_officer_id_idx ON public.plate_scan(scanned_by_officer_id);
CREATE INDEX plate_scan_station_id_idx ON public.plate_scan(station_id);
CREATE INDEX surveillance_record_case_id_idx ON public.surveillance_record(case_id);
CREATE INDEX surveillance_record_division_id_idx ON public.surveillance_record(division_id);
CREATE INDEX surveillance_record_command_id_idx ON public.surveillance_record(command_id);
CREATE INDEX suspect_division_id_idx ON public.suspect(division_id);
CREATE INDEX suspect_command_id_idx ON public.suspect(command_id);
CREATE INDEX suspect_created_by_idx ON public.suspect(created_by);
CREATE INDEX watchlist_division_id_idx ON public.watchlist(division_id);
CREATE INDEX watchlist_command_id_idx ON public.watchlist(command_id);
CREATE INDEX watchlist_case_id_idx ON public.watchlist(case_id);
CREATE INDEX watchlist_suspect_id_idx ON public.watchlist(suspect_id);
CREATE INDEX informant_division_id_idx ON public.informant(division_id);
CREATE INDEX informant_command_id_idx ON public.informant(command_id);
CREATE INDEX reward_points_division_id_idx ON public.reward_points(division_id);
CREATE INDEX reward_points_command_id_idx ON public.reward_points(command_id);
CREATE INDEX reward_points_citizen_account_id_idx ON public.reward_points(citizen_account_id);
CREATE INDEX audit_log_division_id_idx ON public.audit_log(division_id);
CREATE INDEX audit_log_command_id_idx ON public.audit_log(command_id);
CREATE INDEX notification_audience_division_id_idx ON public.notification(audience_division_id);
CREATE INDEX notification_audience_command_id_idx ON public.notification(audience_command_id);
CREATE INDEX suspect_case_case_id_idx ON public.suspect_case(case_id);
