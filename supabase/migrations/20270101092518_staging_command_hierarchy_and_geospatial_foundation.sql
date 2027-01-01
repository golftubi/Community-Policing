-- Staging-only: establish the LGA -> LCDA Command hierarchy and private geospatial foundation.
-- No directory rows or boundary geometries are seeded by this migration.
-- Production is not targeted by this migration.

create extension if not exists postgis with schema extensions;

alter table public.command
  add column if not exists parent_command_id uuid;

alter table public.command
  alter column division_id set not null;

alter table public.command
  add constraint command_id_division_id_key unique (id, division_id);

alter table public.command
  add constraint command_division_id_fkey
  foreign key (division_id) references public.division(id)
  on update restrict on delete restrict;

alter table public.command
  add constraint command_parent_same_division_fkey
  foreign key (parent_command_id, division_id)
  references public.command(id, division_id)
  on update restrict on delete restrict;

alter table public.command
  add constraint command_parent_not_self_check
  check (parent_command_id is null or parent_command_id <> id);

create or replace function private.validate_command_parent()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_parent_type text;
begin
  if new.type = 'Local Government' then
    if new.parent_command_id is not null then
      raise exception 'An LGA Command cannot have a parent Command';
    end if;
  elsif new.type = 'Local Council Development Area' then
    if new.parent_command_id is null then
      raise exception 'An LCDA Command must reference its parent LGA Command';
    end if;

    select c.type
      into v_parent_type
      from public.command c
     where c.id = new.parent_command_id
       and c.division_id = new.division_id;

    if v_parent_type is distinct from 'Local Government' then
      raise exception 'An LCDA parent must be an LGA Command in the same Division';
    end if;
  else
    raise exception 'Unsupported Command type: %', new.type;
  end if;

  return new;
end;
$$;

drop trigger if exists command_parent_validation on public.command;
create trigger command_parent_validation
before insert or update of type, parent_command_id, division_id
on public.command
for each row execute function private.validate_command_parent();

create table private.boundary_dataset (
  id uuid primary key default gen_random_uuid(),
  version text not null unique,
  source_authority text not null,
  source_title text not null,
  source_reference text,
  source_checksum_sha256 text,
  coordinate_reference_system text not null default 'OGC:CRS84',
  status text not null default 'draft'
    check (status in ('draft','validated','approved','active','retired','rejected')),
  received_at timestamptz,
  validated_at timestamptz,
  approved_at timestamptz,
  approved_by uuid,
  effective_from date,
  effective_to date,
  validation_notes text,
  created_at timestamptz not null default now(),
  check (effective_to is null or effective_from is null or effective_to >= effective_from)
);

create unique index boundary_dataset_single_active_idx
  on private.boundary_dataset (status)
  where status = 'active';

create table private.command_boundary (
  id uuid primary key default gen_random_uuid(),
  dataset_id uuid not null references private.boundary_dataset(id) on delete restrict,
  command_id uuid not null references public.command(id) on update restrict on delete restrict,
  source_feature_id text,
  source_feature_name text,
  boundary extensions.geometry(MultiPolygon, 4326) not null,
  created_at timestamptz not null default now(),
  unique (dataset_id, command_id),
  check (extensions.st_srid(boundary) = 4326),
  check (not extensions.st_isempty(boundary)),
  check (extensions.st_isvalid(boundary))
);

create index command_boundary_geom_gist_idx
  on private.command_boundary using gist (boundary);

create index command_boundary_command_dataset_idx
  on private.command_boundary (command_id, dataset_id);

alter table private.boundary_dataset enable row level security;
alter table private.command_boundary enable row level security;

revoke all on table private.boundary_dataset from public, anon, authenticated;
revoke all on table private.command_boundary from public, anon, authenticated;
revoke all on function private.validate_command_parent() from public, anon, authenticated;
