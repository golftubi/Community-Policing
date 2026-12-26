# Staging Implementation: Active Officer Identity Guard and Restricted Incident Intake

**Environment:** isolated Supabase staging project `community-policing-staging` (`lyehnkjstbdvpkikvgfm`)  
**Branch:** `qa/staging-recovery`  
**Production impact:** none. No production project access, data, settings, deployments or credentials were used.

## Implemented

- Added a private `private.require_active_officer_identity()` guard. It derives the caller from `auth.uid()` and requires:
  - an identity link for that exact Auth user;
  - identity status `active`;
  - linked personnel record status `Active`;
  - an existing profile with `read_only = false`.
- Added authenticated RPC `public.submit_officer_incident_intake(...)`.
  - The client cannot supply reporter Auth ID or officer ID.
  - The RPC accepts incident narrative/category/time and optional GPS, landmark and address details.
  - GPS latitude/longitude must be supplied together; GPS capture time is required with coordinates.
  - An idempotency key prevents duplicate submissions and rejects reuse of a key with a different payload.
  - Every new record is inserted into `private.incident_intake` with `location_status = pending_location` and `location_review_required = true`.
  - A corresponding append-only `submitted` review-history event is written.
  - The function does not assign a division/command, create a public `incident`, attach evidence, or grant read access to intake records.
- RPC execution is granted to `authenticated` only; explicitly revoked from `public`, `anon` and `service_role`. The private helper has no client execution grant. Both functions use SECURITY DEFINER with an empty search path and fully qualified object references.

## Deliberately not implemented

- No Auth accounts, officer identity links or profile authority assignments were created.
- No identity provisioning/linking endpoint was created. The authoritative provisioning actor and approval chain must be formally designated before a trusted process can create or activate identity links.
- No evidence-submission endpoint was created. The rule that only Intelligence officers may submit evidence is accepted, but the exact Intelligence authority mapping and evidence workflow/storage controls need their own implementation and tests.
- No geographic resolver, boundary polygon, reviewer appointment, review RPC, command attribution or public incident promotion was created.
- No changes to existing public-table RLS policies or frontend code.

## Verification performed

- Migration applied successfully in the isolated staging project.
- Catalog inspection confirmed both functions are SECURITY DEFINER with `search_path = ''`.
- Catalog inspection confirmed the helper has no execution privilege for `anon`, `authenticated` or `service_role`.
- RPC execution grants were tightened after inspection; authenticated is the intended caller role.
- Private intake, identity and review-event tables remain without direct grants to client roles.
- No Auth users exist in staging, so authenticated positive/negative end-to-end tests have **not** been run. These require synthetic accounts and trusted identity-link provisioning.
- Idempotency, GPS validation and append-only history behavior have not yet been exercised through authenticated API tests.

## Next gates

1. Approve and implement a controlled identity-provisioning workflow, with designated authorised provisioners, dual-control/approval if required, and immutable audit history.
2. Create synthetic staging Auth users and officer records only after that provisioning workflow is ready.
3. Run authenticated API tests: unlinked, pending, suspended, revoked, inactive personnel, read-only profile, active linked officer, spoofed officer ID attempts, malformed GPS, duplicate idempotency key and changed-payload key reuse.
4. Design Intelligence-only evidence submission separately, including case/geographic scope and evidence integrity.
5. Keep all incident intake restricted until the geographic authority and review chain are validated.

**Status:** schema and RPC foundation applied; not yet end-to-end QA certified; not production-ready.
