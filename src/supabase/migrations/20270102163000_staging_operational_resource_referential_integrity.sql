-- Staging-only referential integrity for operational resource records.
-- All affected tables were verified empty before application.
-- RESTRICT preserves audit/history references rather than silently cascading deletion.
alter table public.drone_mission
  add constraint drone_mission_drone_id_fkey
  foreign key (drone_id) references public.drone(id) on delete restrict;

alter table public.drone_mission
  add constraint drone_mission_pilot_officer_id_fkey
  foreign key (pilot_officer_id) references public.officer(id) on delete restrict;

alter table public.reward_points
  add constraint reward_points_related_incident_id_fkey
  foreign key (related_incident_id) references public.incident(id) on delete restrict;

alter table public.reward_points
  add constraint reward_points_citizen_account_id_fkey
  foreign key (citizen_account_id) references public.citizen_account(id) on delete restrict;

create index if not exists drone_mission_drone_id_idx
  on public.drone_mission(drone_id);
create index if not exists drone_mission_pilot_officer_id_idx
  on public.drone_mission(pilot_officer_id);
create index if not exists reward_points_related_incident_id_idx
  on public.reward_points(related_incident_id);
create index if not exists reward_points_citizen_account_id_idx
  on public.reward_points(citizen_account_id);
