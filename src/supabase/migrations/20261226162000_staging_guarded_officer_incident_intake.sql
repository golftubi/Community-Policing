-- Staging only: authenticated officer incident intake.
-- Identity is resolved from auth.uid(); client-supplied officer identifiers are never accepted.
-- Geographic assignment and promotion to public.incident are intentionally out of scope.

create or replace function private.require_active_officer_identity()
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_auth_user_id uuid := auth.uid();
  v_officer_id uuid;
begin
  if v_auth_user_id is null then
    raise exception using errcode = '28000', message = 'Authentication required';
  end if;

  select i.officer_id
    into v_officer_id
  from private.officer_auth_identity i
  join public.officer o on o.id = i.officer_id
  join public.profiles p on p.id = i.auth_user_id
  where i.auth_user_id = v_auth_user_id
    and i.status = 'active'
    and lower(btrim(coalesce(o.status, ''))) = 'active'
    and p.read_only = false;

  if v_officer_id is null then
    raise exception using errcode = '42501', message = 'An active, linked officer account is required';
  end if;

  return v_officer_id;
end;
$$;

revoke all on function private.require_active_officer_identity() from public, anon, authenticated;

create or replace function public.submit_officer_incident_intake(
  p_idempotency_key uuid,
  p_title text,
  p_description text,
  p_category text,
  p_incident_occurred_at timestamptz default null,
  p_latitude numeric default null,
  p_longitude numeric default null,
  p_gps_accuracy_m numeric default null,
  p_gps_captured_at timestamptz default null,
  p_landmark_name text default null,
  p_landmark_type text default null,
  p_landmark_description text default null,
  p_address_description text default null
)
returns table (intake_id uuid, location_status text)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_officer_id uuid;
  v_intake_id uuid;
  v_existing record;
begin
  v_officer_id := private.require_active_officer_identity();

  if p_idempotency_key is null then
    raise exception using errcode = '22023', message = 'An idempotency key is required';
  end if;

  if (p_latitude is null) <> (p_longitude is null) then
    raise exception using errcode = '22023', message = 'Latitude and longitude must be supplied together';
  end if;

  if p_latitude is not null and p_gps_captured_at is null then
    raise exception using errcode = '22023', message = 'GPS capture timestamp is required when coordinates are supplied';
  end if;

  if p_latitude is null and (p_gps_accuracy_m is not null or p_gps_captured_at is not null) then
    raise exception using errcode = '22023', message = 'GPS accuracy and capture timestamp require coordinates';
  end if;

  insert into private.incident_intake (
    idempotency_key, reporter_auth_user_id, reporter_officer_id,
    title, description, category, incident_occurred_at,
    latitude, longitude, gps_accuracy_m, gps_captured_at,
    landmark_name, landmark_type, landmark_description, address_description,
    location_status, location_review_required
  )
  values (
    p_idempotency_key, v_user_id, v_officer_id,
    btrim(p_title), btrim(p_description), btrim(p_category), p_incident_occurred_at,
    p_latitude, p_longitude, p_gps_accuracy_m, p_gps_captured_at,
    nullif(btrim(p_landmark_name), ''), nullif(btrim(p_landmark_type), ''),
    nullif(btrim(p_landmark_description), ''), nullif(btrim(p_address_description), ''),
    'pending_location', true
  )
  on conflict (reporter_auth_user_id, idempotency_key) do nothing
  returning id into v_intake_id;

  if v_intake_id is null then
    select * into v_existing
    from private.incident_intake
    where reporter_auth_user_id = v_user_id
      and idempotency_key = p_idempotency_key;

    if not found then
      raise exception using errcode = '40001', message = 'Submission could not be confirmed; retry safely';
    end if;

    if v_existing.reporter_officer_id is distinct from v_officer_id
       or v_existing.title is distinct from btrim(p_title)
       or v_existing.description is distinct from btrim(p_description)
       or v_existing.category is distinct from btrim(p_category)
       or v_existing.incident_occurred_at is distinct from p_incident_occurred_at
       or v_existing.latitude is distinct from p_latitude
       or v_existing.longitude is distinct from p_longitude
       or v_existing.gps_accuracy_m is distinct from p_gps_accuracy_m
       or v_existing.gps_captured_at is distinct from p_gps_captured_at
       or v_existing.landmark_name is distinct from nullif(btrim(p_landmark_name), '')
       or v_existing.landmark_type is distinct from nullif(btrim(p_landmark_type), '')
       or v_existing.landmark_description is distinct from nullif(btrim(p_landmark_description), '')
       or v_existing.address_description is distinct from nullif(btrim(p_address_description), '') then
      raise exception using errcode = '22023', message = 'Idempotency key was already used for a different submission';
    end if;

    v_intake_id := v_existing.id;
  else
    insert into private.incident_location_review_event (
      intake_id, actor_user_id, event_type, previous_status, next_status, reason_code
    ) values (
      v_intake_id, v_user_id, 'submitted', null, 'pending_location', 'officer_intake_submitted'
    );
  end if;

  return query select v_intake_id, 'pending_location'::text;
end;
$$;

revoke all on function private.require_active_officer_identity() from public, anon, authenticated;
revoke all on function public.submit_officer_incident_intake(
  uuid, text, text, text, timestamptz, numeric, numeric, numeric, timestamptz, text, text, text, text
) from public, anon, service_role;
grant execute on function public.submit_officer_incident_intake(
  uuid, text, text, text, timestamptz, numeric, numeric, numeric, timestamptz, text, text, text, text
) to authenticated;

comment on function public.submit_officer_incident_intake(
  uuid, text, text, text, timestamptz, numeric, numeric, numeric, timestamptz, text, text, text, text
) is 'Authenticated officer-only restricted incident intake. Reporter identity is derived from auth.uid(); no command attribution or public incident promotion occurs.';
