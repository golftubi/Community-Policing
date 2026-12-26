create table private.officer_auth_identity (
  auth_user_id uuid primary key references auth.users(id) on delete restrict,
  officer_id uuid not null unique references public.officer(id) on delete restrict,
  status text not null default 'pending'
    check (status in ('pending','active','suspended','revoked')),
  linked_at timestamptz,
  linked_by uuid references auth.users(id) on delete restrict,
  suspended_at timestamptz,
  revoked_at timestamptz,
  reason_code text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint officer_auth_identity_active_link_check
    check (status <> 'active' or linked_at is not null),
  constraint officer_auth_identity_suspended_check
    check (status <> 'suspended' or suspended_at is not null),
  constraint officer_auth_identity_revoked_check
    check (status <> 'revoked' or revoked_at is not null)
);
comment on table private.officer_auth_identity is
  'Protected one-to-one Auth-user to officer-personnel mapping. No client access; lifecycle changes require trusted provisioning logic.';
alter table private.officer_auth_identity enable row level security;
revoke all on table private.officer_auth_identity from public, anon, authenticated;

create table private.incident_intake (
  id uuid primary key default gen_random_uuid(),
  idempotency_key uuid not null,
  reporter_auth_user_id uuid not null references auth.users(id) on delete restrict,
  reporter_officer_id uuid not null references public.officer(id) on delete restrict,
  title text not null check (char_length(btrim(title)) between 3 and 180),
  description text not null check (char_length(btrim(description)) between 3 and 12000),
  category text not null check (char_length(btrim(category)) between 1 and 100),
  incident_occurred_at timestamptz,
  received_at timestamptz not null default now(),
  latitude numeric(10,7),
  longitude numeric(10,7),
  gps_accuracy_m numeric(9,2) check (gps_accuracy_m is null or gps_accuracy_m >= 0),
  gps_captured_at timestamptz,
  landmark_name text,
  landmark_type text,
  landmark_description text,
  address_description text,
  location_status text not null default 'pending_location'
    check (location_status in ('pending_location','provisional','confirmed','rejected')),
  candidate_division_id uuid,
  candidate_command_id uuid,
  confirmed_division_id uuid,
  confirmed_command_id uuid,
  boundary_dataset_version text,
  location_review_required boolean not null default true,
  created_at timestamptz not null default now(),
  constraint incident_intake_latitude_check check (latitude is null or latitude between -90 and 90),
  constraint incident_intake_longitude_check check (longitude is null or longitude between -180 and 180),
  constraint incident_intake_gps_pair_check check ((latitude is null and longitude is null) or (latitude is not null and longitude is not null)),
  constraint incident_intake_confirmed_scope_check check (
    location_status <> 'confirmed' or
    (confirmed_division_id is not null and confirmed_command_id is not null and boundary_dataset_version is not null)
  )
);
create unique index incident_intake_reporter_idempotency_uidx
  on private.incident_intake (reporter_auth_user_id, idempotency_key);
create index incident_intake_status_received_idx
  on private.incident_intake (location_status, received_at);
comment on table private.incident_intake is
  'Restricted officer incident intake before promotion to public.incident. Geographic scope is not trusted until confirmed by approved boundary resolution or authorised review.';
alter table private.incident_intake enable row level security;
revoke all on table private.incident_intake from public, anon, authenticated;

create table private.incident_location_review_event (
  id uuid primary key default gen_random_uuid(),
  intake_id uuid not null references private.incident_intake(id) on delete restrict,
  actor_user_id uuid references auth.users(id) on delete restrict,
  event_type text not null check (event_type in ('submitted','candidate_resolved','review_assigned','confirmed','rejected','correction','escalated')),
  previous_status text check (previous_status is null or previous_status in ('pending_location','provisional','confirmed','rejected')),
  next_status text check (next_status is null or next_status in ('pending_location','provisional','confirmed','rejected')),
  reason_code text,
  event_details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index incident_location_review_event_intake_time_idx
  on private.incident_location_review_event (intake_id, created_at);
comment on table private.incident_location_review_event is
  'Append-only geographic review history. Client roles have no direct privileges; writes must be mediated by trusted audited functions.';
alter table private.incident_location_review_event enable row level security;
revoke all on table private.incident_location_review_event from public, anon, authenticated;
