# Original Supabase Security Review — Read-only metadata audit

Date: 2026-12-26
Project: Community Policing production Supabase (ckrcqevyxbvfzeirdbbv)
Scope: PostgreSQL catalog metadata and function/policy definitions only. No application rows, Auth users, secrets, or operational records were queried. No database changes were made.

## Executive result

**Production security sign-off is blocked.** The catalog review identified a potentially critical privilege-escalation path through self-service profile updates. Treat it as a release blocker until reproduced safely in staging and corrected there, then independently reviewed before any production change.

## Critical finding: self-service profile update can alter authorization attributes

Observed production metadata:
- public.profiles has an UPDATE policy named profiles_update_own_or_admin.
- Its USING predicate is (id = auth.uid()) OR private.is_admin().
- The policy has no explicit WITH CHECK expression. PostgreSQL applies the USING expression as the new-row check when WITH CHECK is omitted.
- authenticated has table-level UPDATE privilege on public.profiles.
- authenticated has column-level UPDATE privilege on role, police_role, read_only, access_scope, department, org_level, division_id, and command_id.
- private.is_admin() returns true when the caller's own profiles.role is admin.

**Impact:** a signed-in user who can update their own profile row may be able to change their own role and scope attributes, including elevating role to admin, then satisfy administrator checks. The row-ownership predicate alone does not protect privileged columns. This is a critical potential account-to-admin escalation. No exploit was attempted against production.

**Required staging remediation design:** remove self-service UPDATE access to authorization-controlled columns. Prefer column-level grants for narrowly defined safe self-editable fields, with separate administrator-only operations for role/scope changes; alternatively route privileged changes through a hardened server-side function with explicit authorization and immutable actor checks. Add regression tests proving ordinary users cannot modify any authorization attribute, including via direct REST/PostgREST requests. Ensure read_only is enforced server-side, not merely in UI.

## Other material findings

### Anonymous citizen endpoints
- public.get_citizen_summary(p_phone text) is SECURITY DEFINER and executable by anon and authenticated. It returns display name, points, report count, verification flag, and status for a matching phone number. This creates a phone-number enumeration/privacy risk if phone numbers can be guessed or obtained.
- public.submit_citizen_report(...) is SECURITY DEFINER and executable by anon and authenticated. It validates a minimum phone length and minimum description length, accepts optional display name/type/location/LGA/media URL and coordinates, creates or updates a citizen account, creates an incident, and awards pending reward points.
- The public report RPC has no visible database-side rate limit or anti-automation control in its function body. Input length caps, allowed incident types, media URL allowlisting, abuse throttling, idempotency, and reward integrity require review.
- No citizen/account rows were read and no anonymous endpoint was invoked.

### RLS and grants
- All 30 public application tables were previously inventoried as RLS-enabled.
- The catalog lists 93 public policies across 28 tables.
- officer_credential and push_config were observed as RLS-enabled without policies. This is default-deny for ordinary roles when RLS applies, but grants and access paths still need deliberate review.
- anon and authenticated have broad table-level privileges on several RLS-protected tables, including profiles, incident, citizen_account, audit_log, and officer_credential. RLS is therefore a critical security boundary.
- Several policies are role-based and do not consistently apply organization-level scope. Review cross-division and cross-command access against the intended operating model.
- The incident SELECT policy includes all rows where source = 'Citizen' for any authenticated user. Confirm whether that exposes citizen reporter details or sensitive incident fields beyond the intended audience.
- audit_log permits INSERT to any authenticated user. The recovered frontend reads audit records but has no client-side audit insert. Determine the trusted audit writer and prevent users from forging audit events or altering attribution.
- The notification UPDATE policy permits a user to update their own notification row; verify that clients cannot alter fields beyond read (for example delivery status, channel, or emergency flags).

### Private schema and RPC exposure
- anon and authenticated have USAGE on the private schema in database ACL metadata.
- Several SECURITY DEFINER helper functions in private have EXECUTE grants for anon and authenticated.
- current_setting('pgrst.db_schemas', true) returned NULL in this inspection. API-exposed schema configuration is therefore not confirmed. Do not infer that private is or is not externally callable until Supabase API settings are checked through an authoritative project configuration view.
- Private-schema USAGE grants should be narrowed where not required. Keep helper functions outside exposed schemas and revoke unnecessary EXECUTE grants, while preserving internal policy/trigger call paths.

### Push delivery
- private.push_dispatch() reads push_config and posts to the production send-push Edge Function using a shared secret. The secret value was not selected or recorded.
- send-push has verify_jwt=false and performs its own shared-secret check (source recovered separately at docs/recovery/edge-functions/send-push/index.ts).
- Keep the secret out of Git and logs. Review rotation, replay resistance, request authentication, delivery idempotency, and whether the function accepts only the intended action and notification IDs.

### Integrity-critical functions
- private.route_incident() assigns incident command/division using manual assignment, address matching, or nearest command coordinates, with a 60 km GPS threshold. Test edge cases, ambiguous command names, out-of-coverage GPS, and mismatched written/GPS locations.
- private.notify_incident() generates scoped notifications after incident insertion. Review scope logic against the role/scope matrix and test that no unrelated command receives sensitive details.
- private.occurrence_book_chain_hash() creates a SHA-256 hash chain using the prior hash, entry number, type, officer name, narrative, and occurred-at timestamp.
- public.verify_occurrence_book_chain() is SECURITY DEFINER and checks private.is_admin() before verifying the chain. Test tampering, concurrent inserts, sequence behavior, and verification permissions in staging.
- private.handle_new_user() creates a profiles row with role user after Auth user insertion.

## Function inventory recovered

15 private functions: auth_access_scope(), auth_command_id(), auth_department(), auth_division_id(), auth_org_level(), auth_read_only(), auth_role(), handle_new_user(), haversine_km(...), in_org_scope(...), is_admin(), notify_incident(), occurrence_book_chain_hash(), push_dispatch(), route_incident().

7 public functions: get_citizen_summary(p_phone), get_push_public_key(), remove_push_subscription(p_endpoint), send_test_push(), submit_citizen_report(...), upsert_push_subscription(...), verify_occurrence_book_chain().

## Trigger inventory recovered
- auth.users AFTER INSERT → private.handle_new_user()
- public.incident BEFORE INSERT → private.route_incident()
- public.incident AFTER INSERT → private.notify_incident()
- public.notification AFTER INSERT, statement-level with transition table → private.push_dispatch()
- public.occurrence_book BEFORE INSERT → private.occurrence_book_chain_hash()

## Migration/source recovery limitation

The production database reports 35 applied migration version/name records, but the original migration SQL files were not available from the migration listing. Do not reconstruct historical migrations by guessing. Generated database types, function definitions, policy catalog, trigger definitions, and recovery notes are snapshots of current metadata, not a substitute for original migration history.

## Next safe actions
1. Preserve production as read-only.
2. Confirm API-exposed schemas using Supabase project API settings.
3. Build a precise staging-only schema and authorization test plan from recovered metadata.
4. Reproduce the profile self-escalation test using synthetic staging accounts only.
5. Correct and test authorization grants/policies in staging, including direct API requests and all role/scope combinations.
6. Review anonymous citizen endpoints, incident visibility, audit-log trust, notification field updates, and push authentication.
7. Recover original migration SQL from the original source repository/backup if available; otherwise document current-state reconstruction as a new baseline, not original migrations.

## Safety boundary

This review made no DDL, DML, grants, policy, configuration, Auth, Edge Function, or production data changes. The production project remains unchanged by this audit.