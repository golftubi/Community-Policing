-- Prevent audit history truncation as well as row updates and deletes.
create trigger project_security_owner_event_no_truncate
before truncate on private.project_security_owner_event
for each statement execute function private.reject_owner_audit_mutation();