create or replace function private.prevent_incident_location_review_event_mutation()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'incident location review history is append-only';
end;
$$;
revoke all on function private.prevent_incident_location_review_event_mutation() from public, anon, authenticated;
create trigger incident_location_review_event_no_mutation
before update or delete on private.incident_location_review_event
for each row execute function private.prevent_incident_location_review_event_mutation();
