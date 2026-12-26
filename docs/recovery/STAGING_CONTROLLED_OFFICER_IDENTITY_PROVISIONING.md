# Staging Controlled Officer Identity Provisioning

**Environment:** isolated Supabase staging project `community-policing-staging` (`lyehnkjstbdvpkikvgfm`)  
**Branch:** `qa/staging-recovery`  
**Production impact:** none. Production was not accessed or changed.

## Implemented

- Private `officer_identity_provisioner` allowlist with pending/active/revoked status. It is empty; this migration appoints nobody.
- Private `officer_identity_event` audit table with append-only update/delete protection.
- `request_officer_identity_link`: requires an active appointed provisioner, existing Auth user/profile, active officer personnel record, unique unlinked user/officer, and reason code. Creates a pending link only.
- `activate_officer_identity_link`: requires a different active provisioner from the requestor (two-person approval), rechecks officer active status and target profile not read-only, then activates the link.
- `change_officer_identity_status`: allows an active provisioner to suspend or revoke a pending/active/suspended link with a reason and audit event.
- All public RPCs are SECURITY DEFINER with empty search_path and fully qualified objects; execution is granted to authenticated only and revoked from public, anon and service_role. Private helper is not client-executable.
- Provisioner and audit tables have RLS enabled and no grants to client or service roles.

## Not appointed / not exercised

No provisioner is appointed. The authorised appointing authority and operating procedure remain to be formally approved. The provisioner allowlist is empty, so these RPCs fail closed for every user. No Auth users, officer links, or test records were created. No account was created, activated, suspended or revoked.

## Verification

- Catalog confirms all three RPCs are SECURITY DEFINER with `search_path = ''`.
- Catalog confirms anon execution false, authenticated execution true, service_role execution false.
- Provisioner and event tables have RLS enabled.
- Append-only audit trigger exists.
- Counts at verification: 0 provisioner records, 0 identity events, 0 identity links.
- Authenticated lifecycle tests remain pending until two approved synthetic staging provisioners and synthetic target users/personnel records can be established.

## Governance gates

1. Name the appointing authority and formally approve the provisioner eligibility, appointment, removal and review process.
2. Appoint at least two distinct synthetic staging provisioners using a controlled administrative migration after approval.
3. Create synthetic Auth users and synthetic officer records only in staging.
4. Test request, same-person approval denial, second-person approval, duplicate link rejection, inactive personnel rejection, read-only target rejection, suspension, revocation and append-only audit.
5. Do not appoint production provisioners or create production officer accounts under this staging work.
