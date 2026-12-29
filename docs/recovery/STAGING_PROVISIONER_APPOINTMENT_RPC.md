# Staging Provisioner Appointment Controls

**Status:** Database controls implemented; authenticated RPC available; browser UI integration and live-session test pending.
**Environment:** `community-policing-staging` only.
**Branch:** `qa/staging-recovery`.
**Production:** Not accessed or modified.

## Scope

The project/security owner binding is limited to staging officer-identity provisioner governance. It does not confer general application administrator privileges or production authority.

## Appointment controls

The private function `private.appoint_officer_identity_provisioner(uuid,text,text)` is the enforcement boundary. The public PostgREST wrapper `public.appoint_staging_officer_identity_provisioner(uuid,text,text)` is SECURITY INVOKER and delegates to that private function.

The owner-check wrapper `public.is_staging_project_security_owner()` is also SECURITY INVOKER.

The appointment function:
- Requires an authenticated caller bound as the active staging project/security owner.
- Rejects self-appointment.
- Restricts targets to the two existing synthetic staging provisioner accounts.
- Requires an existing Auth user, confirmed email, profile, and `read_only = false`.
- Enforces a maximum of two pending/active provisioner records.
- Serializes appointment transactions by locking the singleton owner registry row.
- Rejects any account that already has a provisioner record, including revoked records.
- Writes a `provisioner_appointed` event to the append-only project-security-owner audit log.
- Uses an empty search path and grants RPC execution only to `authenticated`.

## Verification

- Non-owner appointment attempt rejected.
- Owner self-appointment attempt rejected.
- Non-allowlisted target rejected.
- Owner check wrapper returned true for owner JWT claim simulation and false for a non-owner claim simulation.
- Appointment and owner-check public wrappers are SECURITY INVOKER.
- Anonymous and PUBLIC execution privileges are absent.
- No provisioner records were created.
- No appointment audit events were created.
- Existing two-person permanent-revocation workflow was inspected and left unchanged.

JWT claim simulations are database tests, not proof of a real browser session. The staging application UI has not yet been updated to expose the owner-only appointment action. Browser-session integration, duplicate/concurrency tests, and end-to-end UI tests remain outstanding.

## API call contract

After the staging frontend is updated, the signed-in owner client can call:

```js
await supabase.rpc("is_staging_project_security_owner");

await supabase.rpc("appoint_staging_officer_identity_provisioner", {
  p_auth_user_id: selectedSyntheticProvisionerAuthId,
  p_reason_code: "new_officer_account",
  p_reason_note: null
});
```

The frontend must not rely on a client-side role flag as authorization. The database function remains authoritative. Never expose service-role credentials to the browser.

## Explicitly not done

- Neither synthetic provisioner has been appointed.
- No profile role was elevated.
- No production database, Vercel project, deployment, domain, or user data was changed.
- No permanent-revocation controls were weakened.
