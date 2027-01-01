-- Staging-only cleanup approved by the project owner.
-- Command is the sole operational entity; legacy Station schema is no longer used.
-- Preflight confirmed all affected tables and public.station contained zero rows.
-- No CASCADE is used so unexpected dependencies fail safely.

begin;

alter table public.command
  drop column if exists station_id;

alter table public.division
  drop column if exists headquarters_station_id;

alter table public.officer
  drop column if exists station_id,
  drop column if exists station;

alter table public.camera
  drop column if exists station_id;

alter table public.occurrence_book
  drop column if exists station_id,
  drop column if exists station_name;

alter table public.plate_scan
  drop column if exists station_id;

alter table public.vehicle
  drop column if exists station_id,
  drop column if exists assigned_station;

drop table if exists public.station restrict;

commit;
