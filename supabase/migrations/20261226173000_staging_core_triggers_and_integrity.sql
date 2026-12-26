CREATE OR REPLACE FUNCTION private.handle_new_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  insert into public.profiles (id, email, role)
  values (new.id, new.email, 'user');
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION private.haversine_km(lat1 double precision, lng1 double precision, lat2 double precision, lng2 double precision)
 RETURNS double precision
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select 6371 * 2 * asin(sqrt(
    power(sin(radians((lat2 - lat1) / 2)), 2) +
    cos(radians(lat1)) * cos(radians(lat2)) * power(sin(radians((lng2 - lng1) / 2)), 2)
  ));
$function$;

CREATE OR REPLACE FUNCTION private.notify_incident()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_cmd_name text; v_div_name text; v_addr_div uuid; v_title text; v_msg text;
begin
  select c.name, d.name into v_cmd_name, v_div_name
  from public.command c left join public.division d on d.id = c.division_id
  where c.id = new.command_id;
  select c.division_id into v_addr_div from public.command c where c.id = new.address_command_id;

  v_title := case when new.priority in ('Critical', 'High') then '🚨 ' else '🔔 ' end
             || coalesce(new.priority, 'Medium') || ' — ' || coalesce(new.type, 'Incident');
  v_msg := coalesce(new.title, 'New incident') || ' · ' || coalesce(new.location, 'location not stated')
           || case when v_cmd_name is not null
                   then ' · ' || v_cmd_name || ' Command' || coalesce(' (' || v_div_name || ' Division)', '')
                   else ' · unrouted' end
           || ' · ' || case when coalesce(new.routing_confirmed, false) then 'GPS + address confirmed' else 'location unconfirmed' end;

  insert into public.notification (title, message, type, channel, user_id, link, read, is_emergency_broadcast, delivery_status)
  select v_title, v_msg, 'Incident', 'Push', p.id::text, 'incidents', false,
         (new.priority = 'Critical'), 'Pending'
  from public.profiles p
  where p.id is distinct from new.created_by
    and (
      p.role = 'admin'
      or (
        p.access_scope in ('full', 'department')
        and (p.access_scope = 'full' or p.department = new.department)
        and (
          p.org_level = 'State'
          or (p.org_level = 'Division' and p.division_id in (new.division_id, v_addr_div))
          or (p.org_level = 'Command' and p.command_id in (new.command_id, new.address_command_id))
        )
      )
    );
  return new;
exception when others then
  raise warning 'notify_incident failed: %', sqlerrm;
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION private.occurrence_book_chain_hash()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO '', 'extensions'
AS $function$
declare
  v_prev_hash text;
begin
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('community_policing_occurrence_book_chain', 0));

  select entry_hash into v_prev_hash
  from public.occurrence_book
  order by entry_number desc
  limit 1;

  if v_prev_hash is null then
    v_prev_hash := encode(extensions.digest('OCCURRENCE_BOOK_GENESIS', 'sha256'), 'hex');
  end if;

  new.prev_hash := v_prev_hash;
  new.entry_hash := encode(
    extensions.digest(
      v_prev_hash || '|' || new.entry_number::text || '|' || new.entry_type || '|' ||
      new.officer_name || '|' || new.narrative || '|' || new.occurred_at::text,
      'sha256'
    ),
    'hex'
  );
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION private.route_incident()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_txt text;
  v_gps_id uuid; v_gps_name text; v_gps_div uuid; v_gps_km double precision;
  v_addr_id uuid; v_addr_name text; v_addr_div uuid;
begin
  new.gps_captured := (new.latitude is not null and new.longitude is not null);

  -- Explicitly assigned unit: leave as is.
  if new.command_id is not null then
    new.routing_method := coalesce(new.routing_method, 'manual');
    return new;
  end if;

  -- Written address: longest command name found as whole words in LGA + location text.
  v_txt := replace(lower(coalesce(new.lga, '') || ' ' || coalesce(new.location, '')), '-', ' ');
  select c.id, c.name, c.division_id into v_addr_id, v_addr_name, v_addr_div
  from public.command c
  where v_txt ~ ('\m' || replace(lower(c.name), '-', ' ') || '\M')
  order by length(c.name) desc limit 1;

  -- GPS: nearest command centroid (ignore fixes that are nowhere near Lagos State).
  if new.gps_captured and new.latitude between -90 and 90 and new.longitude between -180 and 180 then
    select c.id, c.name, c.division_id,
           private.haversine_km(new.latitude::float8, new.longitude::float8, c.latitude::float8, c.longitude::float8) as km
      into v_gps_id, v_gps_name, v_gps_div, v_gps_km
    from public.command c
    where c.latitude is not null and c.longitude is not null
    order by km limit 1;
  end if;

  if v_gps_id is not null and v_gps_km <= 60 then
    new.command_id := v_gps_id;
    new.division_id := v_gps_div;
    new.routing_method := 'gps';
    new.routed_distance_km := round(v_gps_km::numeric, 1);
    new.address_command_id := v_addr_id;
    if v_addr_id is null then
      new.routing_confirmed := false;
      new.routing_note := 'GPS → ' || v_gps_name || ' Command. Written address does not name a known command area — please verify.';
    elsif v_addr_id = v_gps_id then
      new.routing_confirmed := true;
      new.routing_note := 'GPS → ' || v_gps_name || ' Command, confirmed by written address.';
    else
      new.routing_confirmed := false;
      new.routing_note := 'GPS → ' || v_gps_name || ' Command, but written address → ' || v_addr_name || ' Command. Both notified — please verify.';
    end if;
  elsif v_addr_id is not null then
    new.command_id := v_addr_id;
    new.division_id := v_addr_div;
    new.address_command_id := v_addr_id;
    new.routing_method := 'address';
    new.routing_confirmed := false;
    new.routing_note := case when new.gps_captured then 'GPS fix is outside Lagos coverage; routed by written address → ' else 'No GPS fix; routed by written address → ' end
                        || v_addr_name || ' Command.';
  else
    new.routing_method := 'none';
    new.routing_confirmed := false;
    new.routing_note := 'Unrouted: no usable GPS and the written address was not recognised. State Overwatch notified only.';
  end if;
  return new;
exception when others then
  -- Never block a report because routing failed.
  new.routing_method := coalesce(new.routing_method, 'none');
  new.routing_confirmed := false;
  new.routing_note := 'Routing error — State Overwatch notified only.';
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.verify_occurrence_book_chain()
 RETURNS TABLE(is_valid boolean, first_broken_entry bigint)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO '', 'extensions'
AS $function$
declare
  r record;
  v_prev_hash text := encode(extensions.digest('OCCURRENCE_BOOK_GENESIS', 'sha256'), 'hex');
  v_expected text;
begin
  if not private.is_admin() then
    raise exception 'Only admins may run an occurrence book integrity check.';
  end if;

  for r in select * from public.occurrence_book order by entry_number asc loop
    v_expected := encode(
      extensions.digest(
        v_prev_hash || '|' || r.entry_number::text || '|' || r.entry_type || '|' ||
        r.officer_name || '|' || r.narrative || '|' || r.occurred_at::text,
        'sha256'
      ),
      'hex'
    );
    if r.prev_hash is distinct from v_prev_hash or r.entry_hash is distinct from v_expected then
      return query select false, r.entry_number;
      return;
    end if;
    v_prev_hash := r.entry_hash;
  end loop;
  return query select true, null::bigint;
end;
$function$;

revoke all on function private.haversine_km(double precision,double precision,double precision,double precision) from public, anon, authenticated;

revoke all on function private.handle_new_user() from public, anon, authenticated;

revoke all on function private.notify_incident() from public, anon, authenticated;

revoke all on function private.occurrence_book_chain_hash() from public, anon, authenticated;

revoke all on function private.route_incident() from public, anon, authenticated;

revoke all on function public.verify_occurrence_book_chain() from public, anon, authenticated;

grant execute on function public.verify_occurrence_book_chain() to authenticated;

drop trigger if exists on_auth_user_created on auth.users;

create trigger on_auth_user_created after insert on auth.users for each row execute function private.handle_new_user();

drop trigger if exists incident_route_before_insert on public.incident;

create trigger incident_route_before_insert before insert on public.incident for each row execute function private.route_incident();

drop trigger if exists incident_notify_after_insert on public.incident;

create trigger incident_notify_after_insert after insert on public.incident for each row execute function private.notify_incident();

drop trigger if exists occurrence_book_before_insert on public.occurrence_book;

create trigger occurrence_book_before_insert before insert on public.occurrence_book for each row execute function private.occurrence_book_chain_hash();
