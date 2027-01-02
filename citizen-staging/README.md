# Community Policing Citizen Portal — Staging

This is an isolated staging build of the public Citizen Portal. It is not the production Citizen Portal.

## Configuration

Set `VITE_CITIZEN_REPORT_ENDPOINT` to the staging Supabase Edge Function:

`https://lyehnkjstbdvpkikvgfm.supabase.co/functions/v1/citizen-report-intake`

No Supabase service-role key or private credential belongs in this frontend. The Edge Function uses the staging project's server-side service-role environment variable.

## Safety

- The visible staging warning must remain until an approved production release.
- Use synthetic test names, phone numbers and incidents only.
- GPS coordinates and accuracy are captured when the visitor grants browser location permission.
- Written address is mandatory.
- A report is not promoted to the operational incident table until State Overwatch confirms its Command.
- Do not change this project to point to the production Supabase project.
