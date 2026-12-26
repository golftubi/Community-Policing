-- Current-state structural baseline reconstructed from production PostgreSQL catalogs.
-- Generated 2026-12-26 for isolated staging only.
-- No production data, auth users, secrets, policies, or client grants included.
-- RLS is enabled on every public application table; anon/authenticated table and sequence grants are revoked.
-- Unique indexes are created before foreign keys to satisfy referenced-key dependencies.

create schema if not exists private;

create sequence public.occurrence_book_entry_seq increment by 1 minvalue 1 maxvalue 9223372036854775807 start with 1 cache 1 no cycle;

create table public."case" (
  id uuid default gen_random_uuid() not null,
  case_ref text,
  title text not null,
  classification text default 'Other'::text not null,
  status text default 'Open'::text,
  priority text default 'Medium'::text,
  department text default 'Intelligence'::text not null,
  summary text not null,
  lead_officer_id uuid,
  lead_officer_name text,
  location_of_interest text,
  persons_of_interest text,
  open_date date not null,
  close_date date,
  court_date date,
  closure_report text,
  judgment text,
  clearance_level text default 'Confidential'::text,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  division_id uuid,
  command_id uuid,
  created_by uuid
);

create table public.audit_log (
  id uuid default gen_random_uuid() not null,
  action text not null,
  actor_name text not null,
  actor_id uuid,
  actor_role text,
  entity text,
  entity_id text,
  details text,
  severity text default 'Info'::text,
  created_at timestamp with time zone default now() not null
);

create table public.body_cam_recording (
  id uuid default gen_random_uuid() not null,
  officer_id uuid,
  officer_name text not null,
  shift_date date not null,
  recording_url text,
  duration text,
  location text,
  latitude numeric,
  longitude numeric,
  start_time timestamp with time zone,
  end_time timestamp with time zone,
  case_ref text,
  status text default 'Uploaded'::text,
  custody_notes text,
  uploaded_by text,
  created_at timestamp with time zone default now() not null
);

create table public.camera (
  id uuid default gen_random_uuid() not null,
  name text not null,
  code text not null,
  location text,
  lga text,
  latitude numeric,
  longitude numeric,
  zone text,
  status text default 'Online'::text,
  feed_url text,
  installed_date date,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null
);

create table public.case_note (
  id uuid default gen_random_uuid() not null,
  case_id uuid not null,
  case_ref text,
  note text not null,
  entry_type text default 'Update'::text,
  author_id uuid,
  author_name text,
  created_at timestamp with time zone default now() not null
);

create table public.citizen_account (
  id uuid default gen_random_uuid() not null,
  phone_number text not null,
  display_name text,
  verified boolean default false,
  total_points numeric default 0,
  reports_submitted numeric default 0,
  status text default 'Active'::text,
  last_active timestamp with time zone,
  created_date_custom date,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null
);

create table public.command (
  id uuid default gen_random_uuid() not null,
  name text not null,
  code text,
  type text default 'Local Council Development Area'::text,
  division_id uuid,
  division_name text not null,
  station_id uuid,
  corps_superintendent_id uuid,
  corps_superintendent_name text,
  deputy_superintendent_id uuid,
  deputy_superintendent_name text,
  officer_count numeric default 0,
  status text default 'Active'::text,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  base44_id text,
  latitude numeric,
  longitude numeric,
  centroid_verified boolean default false not null
);

create table public.division (
  id uuid default gen_random_uuid() not null,
  name text not null,
  code text not null,
  lgas_covered text,
  headquarters_address text,
  headquarters_station_id uuid,
  divisional_commander_id uuid,
  divisional_commander_name text,
  deputy_commander_id uuid,
  deputy_commander_name text,
  assistant_commander_id uuid,
  assistant_commander_name text,
  officer_count numeric default 0,
  status text default 'Active'::text not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  base44_id text
);

create table public.drone (
  id uuid default gen_random_uuid() not null,
  name text not null,
  serial text not null,
  model text,
  status text default 'Available'::text,
  location text,
  battery_level numeric default 100,
  assigned_pilot text,
  last_flight date,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null
);

create table public.drone_mission (
  id uuid default gen_random_uuid() not null,
  mission_ref text not null,
  drone_id uuid not null,
  drone_name text,
  pilot text,
  purpose text,
  area text,
  geo_fence text,
  start_time timestamp with time zone,
  end_time timestamp with time zone,
  status text default 'Planned'::text,
  footage_url text,
  notes text,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null
);

create table public.evidence (
  id uuid default gen_random_uuid() not null,
  case_id uuid not null,
  case_ref text,
  title text not null,
  type text default 'Document'::text,
  file_url text,
  description text,
  collected_by text,
  collected_date date,
  custody_notes text,
  disposition text default 'In Custody'::text,
  disposition_date date,
  disposition_notes text,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null
);

create table public.incident (
  id uuid default gen_random_uuid() not null,
  title text not null,
  type text default 'Other'::text not null,
  priority text default 'Medium'::text not null,
  description text not null,
  location text not null,
  latitude numeric,
  lga text,
  state text default 'Lagos'::text,
  incident_date timestamp with time zone not null,
  status text default 'Reported'::text,
  department text default 'Operations'::text not null,
  source text default 'Internal'::text,
  anonymous boolean default false,
  reporter_name text,
  reporter_phone text,
  reporter_officer_id uuid,
  citizen_account_id uuid,
  citizen_contact text,
  assigned_officer_id uuid,
  assigned_officer_name text,
  case_ref text,
  suspect_info text,
  victims text,
  weapon_involved boolean default false,
  fatalities numeric default 0,
  injuries numeric default 0,
  media_url text,
  points_awarded numeric default 0,
  points_status text default 'Not Applicable'::text,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  longitude numeric,
  division_id uuid,
  command_id uuid,
  created_by uuid,
  gps_captured boolean default false not null,
  gps_accuracy_m numeric,
  routing_method text,
  routing_confirmed boolean,
  routing_note text,
  routed_distance_km numeric,
  address_command_id uuid
);

create table public.informant (
  id uuid default gen_random_uuid() not null,
  informant_code text not null,
  real_name text,
  alias text,
  contact_info text,
  handler_officer_id uuid,
  handler_officer_name text not null,
  reliability_rating text default 'Unverified'::text,
  risk_level text default 'Medium'::text,
  status text default 'Active'::text,
  recruitment_date date,
  last_contact_date date,
  associated_cases text,
  payment_notes text,
  notes text,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null
);

create table public.link (
  id uuid default gen_random_uuid() not null,
  link_ref text,
  source_type text not null,
  source_id uuid,
  source_label text not null,
  target_type text not null,
  target_id uuid,
  target_label text not null,
  relationship_type text not null,
  confidence text default 'Medium'::text,
  notes text,
  created_by text,
  date_created date,
  created_at timestamp with time zone default now() not null
);

create table public.notification (
  id uuid default gen_random_uuid() not null,
  title text not null,
  message text not null,
  type text default 'System'::text,
  channel text default 'In-App'::text,
  user_id text,
  recipient_email text,
  recipient_phone text,
  link text,
  read boolean default false,
  is_emergency_broadcast boolean default false,
  delivery_status text default 'Pending'::text,
  delivery_error text,
  sent_at timestamp with time zone,
  created_at timestamp with time zone default now() not null
);

create table public.occurrence_book (
  id uuid default gen_random_uuid() not null,
  entry_number bigint default nextval('occurrence_book_entry_seq'::regclass) not null,
  entry_type text default 'General Note'::text not null,
  station_id uuid,
  station_name text,
  officer_id uuid,
  officer_name text not null,
  narrative text not null,
  related_incident_id uuid,
  related_case_id uuid,
  occurred_at timestamp with time zone default now() not null,
  created_at timestamp with time zone default now() not null,
  created_by uuid,
  prev_hash text,
  entry_hash text not null
);

create table public.officer (
  id uuid default gen_random_uuid() not null,
  full_name text,
  lnsc_number text,
  service_no text,
  email text,
  phone text,
  gender text,
  rank text not null,
  lnsc_role text default 'Field Officer - Operations'::text,
  department text default 'Operations'::text not null,
  org_level text default 'Command'::text,
  division_id uuid,
  division_name text,
  command_id uuid,
  command_name text,
  station_id uuid,
  station text default 'State Headquarters'::text,
  lga text,
  status text default 'Active'::text,
  join_date date,
  active_cases numeric default 0,
  geographic_supervisor_id uuid,
  geographic_supervisor_name text,
  functional_head_id uuid,
  functional_head_name text,
  password_set boolean default false,
  password_last_changed timestamp with time zone,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  base44_id text
);

create table public.officer_credential (
  id uuid default gen_random_uuid() not null,
  officer_id uuid not null,
  lnsc_number text not null,
  password_hash text not null,
  session_token text,
  session_expires timestamp with time zone,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null
);

create table public.patrol_assignment (
  id uuid default gen_random_uuid() not null,
  assignment_ref text,
  incident_id uuid not null,
  incident_title text,
  vehicle_id uuid,
  vehicle_registration text,
  lead_officer_id uuid,
  lead_officer_name text not null,
  crew text,
  status text default 'Dispatched'::text,
  priority text default 'High'::text,
  dispatch_location text,
  notes text,
  dispatched_at timestamp with time zone,
  completed_at timestamp with time zone,
  created_at timestamp with time zone default now() not null
);

create table public.plate_scan (
  id uuid default gen_random_uuid() not null,
  plate_number text not null,
  scan_location text,
  camera_id uuid,
  camera_name text,
  scanned_at timestamp with time zone,
  vehicle_id uuid,
  vehicle_registration text,
  status text default 'Cleared'::text,
  alert_reason text,
  photo_url text,
  scanned_by text,
  created_at timestamp with time zone default now() not null
);

create table public.profiles (
  id uuid not null,
  role text default 'user'::text not null,
  police_role text,
  department text,
  full_name text,
  email text,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  org_level text,
  division_id uuid,
  division_name text,
  command_id uuid,
  command_name text,
  access_scope text default 'department'::text,
  read_only boolean default false not null
);

create table public.push_config (
  id integer default 1 not null,
  vapid_public_key text,
  vapid_private_key text,
  vapid_subject text default 'https://community-policing-golf90002000-7945.vercel.app'::text not null,
  webhook_secret text default replace(((gen_random_uuid())::text || (gen_random_uuid())::text), '-'::text, ''::text) not null,
  enabled boolean default true not null,
  created_at timestamp with time zone default now() not null
);

create table public.push_delivery_log (
  id uuid default gen_random_uuid() not null,
  notification_id uuid not null,
  subscription_id uuid,
  user_id uuid,
  status text default 'queued'::text not null,
  http_status integer,
  error text,
  payload jsonb,
  created_at timestamp with time zone default now() not null
);

create table public.push_subscription (
  id uuid default gen_random_uuid() not null,
  user_id uuid not null,
  endpoint text not null,
  p256dh text not null,
  auth text not null,
  platform text,
  user_agent text,
  failure_count integer default 0 not null,
  last_error text,
  last_success_at timestamp with time zone,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null
);

create table public.reward_points (
  id uuid default gen_random_uuid() not null,
  participant_type text not null,
  participant_ref text not null,
  participant_name text,
  points numeric not null,
  reason text not null,
  related_incident_id uuid,
  status text default 'Pending'::text,
  awarded_by text,
  date_awarded date,
  created_at timestamp with time zone default now() not null
);

create table public.station (
  id uuid default gen_random_uuid() not null,
  name text not null,
  code text not null,
  type text default 'Divisional HQ'::text not null,
  address text,
  division_id uuid,
  division_name text,
  command_id uuid,
  lga text,
  state text default 'Lagos'::text,
  oc_name text,
  oc_phone text,
  officer_count numeric default 0,
  vehicle_count numeric default 0,
  status text default 'Operational'::text,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null
);

create table public.surveillance_record (
  id uuid default gen_random_uuid() not null,
  record_ref text,
  title text not null,
  surveillance_type text default 'Physical Surveillance'::text not null,
  case_ref text,
  subject text,
  location text,
  date_conducted date not null,
  conducted_by text,
  findings text,
  clearance_level text default 'Confidential'::text,
  status text default 'Ongoing'::text,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null
);

create table public.suspect (
  id uuid default gen_random_uuid() not null,
  suspect_ref text,
  full_name text not null,
  aliases text,
  gender text,
  age_estimate text,
  physical_description text,
  last_known_location text,
  threat_level text default 'Medium'::text not null,
  status text default 'Person of Interest'::text,
  linked_cases text,
  known_offenses text,
  photo_url text,
  notes text,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null
);

create table public.vehicle (
  id uuid default gen_random_uuid() not null,
  registration text not null,
  type text default 'Patrol Van'::text not null,
  assigned_station text,
  status text default 'Available'::text,
  driver_officer_name text,
  capacity numeric default 4,
  last_service_date date,
  flagged boolean default false,
  flag_reason text,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null
);

create table public.watchlist (
  id uuid default gen_random_uuid() not null,
  watchlist_type text not null,
  label text not null,
  reason text not null,
  reference_id text,
  threat_level text default 'Medium'::text,
  status text default 'Active'::text,
  linked_case_ref text,
  alert_on_detection boolean default true,
  notes text,
  added_by text,
  date_added date,
  created_at timestamp with time zone default now() not null
);

alter table public."case" add constraint case_classification_check CHECK (classification = ANY (ARRAY['Surveillance'::text, 'Undercover Operation'::text, 'Informant Report'::text, 'Threat Assessment'::text, 'Counter-terrorism'::text, 'Financial Crime'::text, 'Organized Crime'::text, 'Other'::text]));

alter table public."case" add constraint case_clearance_level_check CHECK (clearance_level = ANY (ARRAY['Restricted'::text, 'Confidential'::text, 'Secret'::text]));

alter table public."case" add constraint case_department_check CHECK (department = ANY (ARRAY['Admin'::text, 'Operations'::text, 'Intelligence'::text]));

alter table public."case" add constraint case_pkey PRIMARY KEY (id);

alter table public."case" add constraint case_priority_check CHECK (priority = ANY (ARRAY['Low'::text, 'Medium'::text, 'High'::text, 'Critical'::text]));

alter table public."case" add constraint case_status_check CHECK (status = ANY (ARRAY['Open'::text, 'Active'::text, 'Pending Review'::text, 'Closed'::text]));

alter table public.audit_log add constraint audit_log_pkey PRIMARY KEY (id);

alter table public.audit_log add constraint audit_log_severity_check CHECK (severity = ANY (ARRAY['Info'::text, 'Warning'::text, 'Critical'::text]));

alter table public.body_cam_recording add constraint body_cam_recording_pkey PRIMARY KEY (id);

alter table public.body_cam_recording add constraint body_cam_recording_status_check CHECK (status = ANY (ARRAY['Uploaded'::text, 'Verified'::text, 'Archived'::text]));

alter table public.camera add constraint camera_pkey PRIMARY KEY (id);

alter table public.camera add constraint camera_status_check CHECK (status = ANY (ARRAY['Online'::text, 'Offline'::text, 'Maintenance'::text]));

alter table public.case_note add constraint case_note_entry_type_check CHECK (entry_type = ANY (ARRAY['Update'::text, 'Statement'::text, 'Action'::text, 'Finding'::text, 'Closure'::text]));

alter table public.case_note add constraint case_note_pkey PRIMARY KEY (id);

alter table public.citizen_account add constraint citizen_account_phone_number_unique UNIQUE (phone_number);

alter table public.citizen_account add constraint citizen_account_pkey PRIMARY KEY (id);

alter table public.citizen_account add constraint citizen_account_status_check CHECK (status = ANY (ARRAY['Active'::text, 'Suspended'::text]));

alter table public.command add constraint command_base44_id_key UNIQUE (base44_id);

alter table public.command add constraint command_division_name_check CHECK (division_name = ANY (ARRAY['Ikeja'::text, 'Badagry'::text, 'Ikorodu'::text, 'Lagos Island'::text, 'Epe'::text]));

alter table public.command add constraint command_pkey PRIMARY KEY (id);

alter table public.command add constraint command_status_check CHECK (status = ANY (ARRAY['Active'::text, 'Inactive'::text]));

alter table public.command add constraint command_type_check CHECK (type = ANY (ARRAY['Local Government'::text, 'Local Council Development Area'::text]));

alter table public.division add constraint division_base44_id_key UNIQUE (base44_id);

alter table public.division add constraint division_name_check CHECK (name = ANY (ARRAY['Ikeja'::text, 'Badagry'::text, 'Ikorodu'::text, 'Lagos Island'::text, 'Epe'::text]));

alter table public.division add constraint division_pkey PRIMARY KEY (id);

alter table public.division add constraint division_status_check CHECK (status = ANY (ARRAY['Active'::text, 'Inactive'::text]));

alter table public.drone add constraint drone_pkey PRIMARY KEY (id);

alter table public.drone add constraint drone_status_check CHECK (status = ANY (ARRAY['Available'::text, 'In Flight'::text, 'Maintenance'::text, 'Decommissioned'::text]));

alter table public.drone_mission add constraint drone_mission_pkey PRIMARY KEY (id);

alter table public.drone_mission add constraint drone_mission_status_check CHECK (status = ANY (ARRAY['Planned'::text, 'Active'::text, 'Completed'::text, 'Aborted'::text]));

alter table public.evidence add constraint evidence_disposition_check CHECK (disposition = ANY (ARRAY['In Custody'::text, 'Presented in Court'::text, 'Returned to Owner'::text, 'Disposed'::text]));

alter table public.evidence add constraint evidence_pkey PRIMARY KEY (id);

alter table public.evidence add constraint evidence_type_check CHECK (type = ANY (ARRAY['Document'::text, 'Photo'::text, 'Video'::text, 'Audio'::text, 'Statement'::text, 'Physical Item'::text, 'Other'::text]));

alter table public.incident add constraint incident_department_check CHECK (department = ANY (ARRAY['Admin'::text, 'Operations'::text, 'Intelligence'::text]));

alter table public.incident add constraint incident_pkey PRIMARY KEY (id);

alter table public.incident add constraint incident_points_status_check CHECK (points_status = ANY (ARRAY['Not Applicable'::text, 'Pending'::text, 'Confirmed'::text]));

alter table public.incident add constraint incident_priority_check CHECK (priority = ANY (ARRAY['Low'::text, 'Medium'::text, 'High'::text, 'Critical'::text]));

alter table public.incident add constraint incident_source_check CHECK (source = ANY (ARRAY['Internal'::text, 'Citizen'::text]));

alter table public.incident add constraint incident_status_check CHECK (status = ANY (ARRAY['Reported'::text, 'Under Investigation'::text, 'Dispatched'::text, 'Resolved'::text, 'Closed'::text]));

alter table public.incident add constraint incident_type_check CHECK (type = ANY (ARRAY['Robbery'::text, 'Assault'::text, 'Burglary'::text, 'Homicide'::text, 'Traffic Accident'::text, 'Kidnapping'::text, 'Cybercrime'::text, 'Public Disturbance'::text, 'Drug Offense'::text, 'Firearm Incident'::text, 'Missing Person'::text, 'Other'::text]));

alter table public.informant add constraint informant_pkey PRIMARY KEY (id);

alter table public.informant add constraint informant_reliability_rating_check CHECK (reliability_rating = ANY (ARRAY['Unverified'::text, 'Usually Reliable'::text, 'Reliable'::text, 'Highly Reliable'::text]));

alter table public.informant add constraint informant_risk_level_check CHECK (risk_level = ANY (ARRAY['Low'::text, 'Medium'::text, 'High'::text, 'Critical'::text]));

alter table public.informant add constraint informant_status_check CHECK (status = ANY (ARRAY['Active'::text, 'Inactive'::text, 'Compromised'::text, 'Deactivated'::text]));

alter table public.link add constraint link_confidence_check CHECK (confidence = ANY (ARRAY['Low'::text, 'Medium'::text, 'High'::text, 'Confirmed'::text]));

alter table public.link add constraint link_pkey PRIMARY KEY (id);

alter table public.link add constraint link_source_type_check CHECK (source_type = ANY (ARRAY['Suspect'::text, 'Vehicle'::text, 'Location'::text, 'Incident'::text, 'Case'::text, 'Informant'::text]));

alter table public.link add constraint link_target_type_check CHECK (target_type = ANY (ARRAY['Suspect'::text, 'Vehicle'::text, 'Location'::text, 'Incident'::text, 'Case'::text, 'Informant'::text]));

alter table public.notification add constraint notification_channel_check CHECK (channel = ANY (ARRAY['In-App'::text, 'Push'::text, 'SMS'::text, 'Email'::text]));

alter table public.notification add constraint notification_delivery_status_check CHECK (delivery_status = ANY (ARRAY['Pending'::text, 'Sent'::text, 'Delivered'::text, 'Failed'::text]));

alter table public.notification add constraint notification_pkey PRIMARY KEY (id);

alter table public.notification add constraint notification_type_check CHECK (type = ANY (ARRAY['Incident'::text, 'Dispatch'::text, 'Intel'::text, 'System'::text, 'Alert'::text]));

alter table public.occurrence_book add constraint occurrence_book_entry_number_key UNIQUE (entry_number);

alter table public.occurrence_book add constraint occurrence_book_entry_type_check CHECK (entry_type = ANY (ARRAY['Incident Report'::text, 'Arrest'::text, 'Complaint'::text, 'Statement'::text, 'Property Deposit'::text, 'Property Release'::text, 'Bail'::text, 'Duty Handover'::text, 'Visitor Log'::text, 'Vehicle Movement'::text, 'General Note'::text]));

alter table public.occurrence_book add constraint occurrence_book_pkey PRIMARY KEY (id);

alter table public.officer add constraint officer_base44_id_key UNIQUE (base44_id);

alter table public.officer add constraint officer_department_check CHECK (department = ANY (ARRAY['Admin'::text, 'Operations'::text, 'Intelligence'::text]));

alter table public.officer add constraint officer_division_name_check CHECK (division_name = ANY (ARRAY['Ikeja'::text, 'Badagry'::text, 'Ikorodu'::text, 'Lagos Island'::text, 'Epe'::text]));

alter table public.officer add constraint officer_gender_check CHECK (gender = ANY (ARRAY['Male'::text, 'Female'::text]));

alter table public.officer add constraint officer_lnsc_role_check CHECK (lnsc_role = ANY (ARRAY['State Head - Admin'::text, 'State Head - Intelligence'::text, 'State Head - Operations'::text, 'State Head - Provost'::text, 'Divisional Commander'::text, 'Deputy Divisional Commander'::text, 'Assistant Divisional Commander'::text, 'Division HOD - Admin'::text, 'Division HOD - Intelligence'::text, 'Division HOD - Operations'::text, 'Division HOD - Provost'::text, 'Parade Instructor'::text, 'Corps Superintendent'::text, 'Deputy Corps Superintendent'::text, 'Command HOD - Admin'::text, 'Command HOD - Intelligence'::text, 'Command HOD - Operations'::text, 'Command HOD - Provost'::text, 'Station Officer'::text, 'Assistant'::text, 'Field Officer - Intelligence'::text, 'Field Officer - Operations'::text]));

alter table public.officer add constraint officer_org_level_check CHECK (org_level = ANY (ARRAY['State'::text, 'Division'::text, 'Command'::text]));

alter table public.officer add constraint officer_pkey PRIMARY KEY (id);

alter table public.officer add constraint officer_status_check CHECK (status = ANY (ARRAY['Active'::text, 'On Leave'::text, 'Suspended'::text, 'Retired'::text]));

alter table public.officer_credential add constraint officer_credential_pkey PRIMARY KEY (id);

alter table public.patrol_assignment add constraint patrol_assignment_pkey PRIMARY KEY (id);

alter table public.patrol_assignment add constraint patrol_assignment_priority_check CHECK (priority = ANY (ARRAY['Low'::text, 'Medium'::text, 'High'::text, 'Critical'::text]));

alter table public.patrol_assignment add constraint patrol_assignment_status_check CHECK (status = ANY (ARRAY['Dispatched'::text, 'En Route'::text, 'On Scene'::text, 'Completed'::text, 'Cancelled'::text]));

alter table public.plate_scan add constraint plate_scan_pkey PRIMARY KEY (id);

alter table public.plate_scan add constraint plate_scan_status_check CHECK (status = ANY (ARRAY['Cleared'::text, 'Flagged'::text]));

alter table public.profiles add constraint profiles_access_scope_check CHECK (access_scope = ANY (ARRAY['full'::text, 'department'::text, 'officer'::text]));

alter table public.profiles add constraint profiles_org_level_check CHECK (org_level = ANY (ARRAY['State'::text, 'Division'::text, 'Command'::text]));

alter table public.profiles add constraint profiles_pkey PRIMARY KEY (id);

alter table public.push_config add constraint push_config_id_check CHECK (id = 1);

alter table public.push_config add constraint push_config_pkey PRIMARY KEY (id);

alter table public.push_delivery_log add constraint push_delivery_log_notification_id_subscription_id_key UNIQUE (notification_id, subscription_id);

alter table public.push_delivery_log add constraint push_delivery_log_pkey PRIMARY KEY (id);

alter table public.push_delivery_log add constraint push_delivery_log_status_check CHECK (status = ANY (ARRAY['queued'::text, 'sent'::text, 'failed'::text, 'expired'::text]));

alter table public.push_subscription add constraint push_subscription_endpoint_key UNIQUE (endpoint);

alter table public.push_subscription add constraint push_subscription_pkey PRIMARY KEY (id);

alter table public.reward_points add constraint reward_points_participant_type_check CHECK (participant_type = ANY (ARRAY['Citizen'::text, 'Officer'::text]));

alter table public.reward_points add constraint reward_points_pkey PRIMARY KEY (id);

alter table public.reward_points add constraint reward_points_reason_check CHECK (reason = ANY (ARRAY['Incident Reported'::text, 'Report Verified'::text, 'Tip Led to Arrest'::text, 'Case Closure Contribution'::text, 'Manual Award'::text, 'Redemption'::text]));

alter table public.reward_points add constraint reward_points_status_check CHECK (status = ANY (ARRAY['Pending'::text, 'Confirmed'::text, 'Reversed'::text]));

alter table public.station add constraint station_division_name_check CHECK (division_name = ANY (ARRAY['Ikeja'::text, 'Badagry'::text, 'Ikorodu'::text, 'Lagos Island'::text, 'Epe'::text]));

alter table public.station add constraint station_pkey PRIMARY KEY (id);

alter table public.station add constraint station_status_check CHECK (status = ANY (ARRAY['Operational'::text, 'Limited'::text, 'Closed'::text]));

alter table public.station add constraint station_type_check CHECK (type = ANY (ARRAY['State Headquarters'::text, 'Divisional HQ'::text, 'Zonal Command'::text, 'Command'::text]));

alter table public.surveillance_record add constraint surveillance_record_clearance_level_check CHECK (clearance_level = ANY (ARRAY['Restricted'::text, 'Confidential'::text, 'Secret'::text]));

alter table public.surveillance_record add constraint surveillance_record_pkey PRIMARY KEY (id);

alter table public.surveillance_record add constraint surveillance_record_status_check CHECK (status = ANY (ARRAY['Ongoing'::text, 'Concluded'::text, 'Archived'::text]));

alter table public.surveillance_record add constraint surveillance_record_surveillance_type_check CHECK (surveillance_type = ANY (ARRAY['Physical Surveillance'::text, 'Electronic Monitoring'::text, 'Informant Debrief'::text, 'Cyber Surveillance'::text, 'Assets Check'::text]));

alter table public.suspect add constraint suspect_gender_check CHECK (gender = ANY (ARRAY['Male'::text, 'Female'::text, 'Unknown'::text]));

alter table public.suspect add constraint suspect_pkey PRIMARY KEY (id);

alter table public.suspect add constraint suspect_status_check CHECK (status = ANY (ARRAY['At Large'::text, 'Person of Interest'::text, 'Under Surveillance'::text, 'Arrested'::text, 'Cleared'::text]));

alter table public.suspect add constraint suspect_threat_level_check CHECK (threat_level = ANY (ARRAY['Low'::text, 'Medium'::text, 'High'::text, 'Extreme'::text]));

alter table public.vehicle add constraint vehicle_pkey PRIMARY KEY (id);

alter table public.vehicle add constraint vehicle_status_check CHECK (status = ANY (ARRAY['Available'::text, 'On Patrol'::text, 'Maintenance'::text, 'Decommissioned'::text]));

alter table public.vehicle add constraint vehicle_type_check CHECK (type = ANY (ARRAY['Patrol Van'::text, 'Pickup'::text, 'Armored Vehicle'::text, 'Motorbike'::text, 'Command Vehicle'::text, 'Ambulance'::text]));

alter table public.watchlist add constraint watchlist_pkey PRIMARY KEY (id);

alter table public.watchlist add constraint watchlist_status_check CHECK (status = ANY (ARRAY['Active'::text, 'Under Review'::text, 'Removed'::text]));

alter table public.watchlist add constraint watchlist_threat_level_check CHECK (threat_level = ANY (ARRAY['Low'::text, 'Medium'::text, 'High'::text, 'Extreme'::text]));

alter table public.watchlist add constraint watchlist_watchlist_type_check CHECK (watchlist_type = ANY (ARRAY['Person'::text, 'Vehicle'::text, 'Location'::text]));

CREATE INDEX case_command_id_idx ON public."case" USING btree (command_id);

CREATE INDEX case_division_id_idx ON public."case" USING btree (division_id);

CREATE INDEX incident_command_id_idx ON public.incident USING btree (command_id);

CREATE INDEX incident_department_idx ON public.incident USING btree (department);

CREATE INDEX incident_division_id_idx ON public.incident USING btree (division_id);

CREATE INDEX incident_source_idx ON public.incident USING btree (source);

CREATE INDEX notification_user_created_idx ON public.notification USING btree (user_id, created_at DESC);

CREATE INDEX occurrence_book_occurred_at_idx ON public.occurrence_book USING btree (occurred_at);

CREATE INDEX occurrence_book_station_idx ON public.occurrence_book USING btree (station_id);

CREATE INDEX officer_command_id_idx ON public.officer USING btree (command_id);

CREATE INDEX officer_department_idx ON public.officer USING btree (department);

CREATE INDEX officer_division_id_idx ON public.officer USING btree (division_id);

CREATE INDEX push_delivery_log_notification_idx ON public.push_delivery_log USING btree (notification_id);

CREATE INDEX push_subscription_user_idx ON public.push_subscription USING btree (user_id);

alter table public.profiles add constraint profiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;

alter table public.push_delivery_log add constraint push_delivery_log_subscription_id_fkey FOREIGN KEY (subscription_id) REFERENCES push_subscription(id) ON DELETE SET NULL;

alter table public.push_subscription add constraint push_subscription_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

alter table public."case" enable row level security;

alter table public.audit_log enable row level security;

alter table public.body_cam_recording enable row level security;

alter table public.camera enable row level security;

alter table public.case_note enable row level security;

alter table public.citizen_account enable row level security;

alter table public.command enable row level security;

alter table public.division enable row level security;

alter table public.drone enable row level security;

alter table public.drone_mission enable row level security;

alter table public.evidence enable row level security;

alter table public.incident enable row level security;

alter table public.informant enable row level security;

alter table public.link enable row level security;

alter table public.notification enable row level security;

alter table public.occurrence_book enable row level security;

alter table public.officer enable row level security;

alter table public.officer_credential enable row level security;

alter table public.patrol_assignment enable row level security;

alter table public.plate_scan enable row level security;

alter table public.profiles enable row level security;

alter table public.push_config enable row level security;

alter table public.push_delivery_log enable row level security;

alter table public.push_subscription enable row level security;

alter table public.reward_points enable row level security;

alter table public.station enable row level security;

alter table public.surveillance_record enable row level security;

alter table public.suspect enable row level security;

alter table public.vehicle enable row level security;

alter table public.watchlist enable row level security;

revoke all on all tables in schema public from anon, authenticated;

revoke all on all sequences in schema public from anon, authenticated;
