# Synthetic Provisioner Fixture Specification — Staging Only

Date: 2026-12-26
Repository: golftubi/Community-Policing
Branch: qa/staging-recovery
Target Supabase project: community-policing-staging (`lyehnkjstbdvpkikvgfm`, eu-west-1)

## Purpose

Define two non-personal, synthetic staging identities for the controlled officer-identity provisioning QA. These are fixture specifications only. They are not accounts, appointments, or credentials.

## Proposed fixtures

| Fixture | Display label | Reserved test email | Intended use |
|---|---|---|---|
| Provisioner A | Synthetic Staging Provisioner A | `provisioner-a@community-policing.test` | Requests identity links and revocations; performs permitted emergency suspensions |
| Provisioner B | Synthetic Staging Provisioner B | `provisioner-b@community-policing.test` | Independent approval, cancellation, and second-person actions |

The `.test` top-level domain is reserved for testing. Do not substitute real email addresses or phone numbers.

## Required account properties

- Created only in the isolated staging Supabase Auth project.
- Email confirmation handled through a staging-only test mechanism; no real email delivery is required.
- No production Auth UUIDs, profiles, officers, citizen data, or credentials may be copied.
- No password, access token, refresh token, magic link, or secret may be committed to GitHub or this document.
- Each fixture must have a synthetic writable profile before appointment.
- Provisioner A and B must be distinct Auth users.
- Neither fixture is an application officer account; provisioner status grants only the narrow staging identity-administration capability.
- Appointment and revocation must be recorded with actor, timestamp, reason, and immutable audit evidence.

## Appointment authority

The formally designated Community Policing project/security owner has been identified by the project owner as the authority responsible for appointing and revoking the two staging provisioners. This designation does not itself create an account or an appointment.

## Execution prerequisites

1. Use a supported Supabase Auth administrative account-creation path for the staging project. Do not insert directly into `auth.users` using SQL.
2. Establish the project owner's authenticated staging identity and verify it independently before implementing or invoking an appointment-authority control.
3. Implement and verify a narrowly scoped appointment/revocation workflow bound to that authenticated authority. No authority UUID is to be guessed or hard-coded.
4. Appoint the two synthetic identities only after the preceding checks pass.
5. Execute the 45-case QA suite; retain redacted outcomes only.

## Current status

- Fixture specifications: prepared.
- Auth users: not created.
- Provisioner appointments: none.
- Provisioner allowlist: empty (verified 2026-12-26).
- Runtime authenticated QA: not run.
- Production: untouched.
- Deployment: none.

## Stop conditions

Stop if the target project cannot be independently confirmed as staging, if Auth administration would require production access, if a real email/phone is required, if the owner identity cannot be bound securely, or if any action would expose credentials or modify production.


## Supported Auth account creation path

Use the Supabase Dashboard for the isolated staging project:

- Dashboard URL: https://supabase.com/dashboard/project/lyehnkjstbdvpkikvgfm/auth/users
- Confirm the project reference is `lyehnkjstbdvpkikvgfm` and the project name is `community-policing-staging` before any write.
- Navigate to Authentication → Users → Add user → Create new user.
- Create the two `.test` identities individually. Do not use Send invitation because the reserved test domains do not receive email.
- If the Dashboard offers email confirmation during creation, confirm only these synthetic test identities.
- Use unique strong temporary passwords and deliver/store them only through an approved secure channel; never paste them into chat, source control, logs, or this document.
- Record the returned Auth UUIDs in the restricted staging test record, not in public Git documentation.
- Verify both users appear in the staging Auth Users list and that no matching users were created in production.

This is the supported administrative path for the current two-account fixture. Do not use SQL inserts into `auth.users`, browser-side admin APIs, or a client-exposed secret/service-role key. The Auth Admin API alternative requires a trusted server and a secret key; it is unnecessary for this small fixture.

Account creation is not appointment. After creation, stop and verify the project, user UUIDs, and writable staging profiles. Do not insert provisioner allowlist rows manually. The controlled appointment workflow must still be implemented and tested so that only the authenticated, formally designated project/security owner can appoint and revoke provisioners.

## Current status after documenting this path

- Supported path documented; not yet executed.
- Auth users remain uncreated.
- Provisioner allowlist remains empty.
- No staging credentials have been collected.
- Production remains untouched.
