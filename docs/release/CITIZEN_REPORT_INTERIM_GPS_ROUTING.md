# Citizen and officer incident intake — interim routing design

## Environment boundary

All work described here is staging-only. The production Citizen Portal and production Supabase project remain untouched. The Citizen Portal currently deployed at `community-policing-citizen-rho.vercel.app` displays a test-environment warning and must not be advertised as an official reporting channel.

## Citizen report path

1. Citizen Portal captures GPS latitude, longitude, capture time and reported accuracy when permission is granted.
2. A written address/landmark is mandatory. Phone is required for this staging flow; anonymous mode hides the name but does not suppress the phone.
3. The frontend sends the payload to the staging `citizen-report-intake` Edge Function. It contains no service-role credential.
4. The Edge Function validates origin and payload, hashes the IP and phone for rate limiting, and calls the service-role-only database RPC.
5. The database stores the report and contact details in `private.citizen_report_intake`. Anonymous/authenticated browser roles have no table privileges.
6. GPS is the primary geographic signal. The database uses point-in-polygon matching only against an active boundary dataset. It does not assign a Command by nearest centroid.
7. Until validated polygons are available, a GPS report is preserved and routed to State Overwatch for manual confirmation. A written-address text match may be shown only as a clearly labelled suggestion, never as GPS confirmation.
8. State Overwatch selects the correct Command; the Division is derived from that Command. The reviewer must record a note if assigning manually or overriding a suggestion.
9. Only after confirmation is a `Citizen` source incident created. The reporter's phone/name remain in the private intake queue and are not copied into the operational incident row by this interim workflow.
10. The confirmed incident generates in-app notifications for the selected Division and Command. Push delivery remains a separate staging blocker.

## Access controls

- Public intake is exposed only through the Edge Function; JWT verification is disabled because citizens are unauthenticated.
- The Edge Function keeps the service-role key server-side and applies IP/phone rate limits.
- The public database RPC is executable only by `service_role`.
- Private intake and rate-limit tables have RLS enabled, no browser policies, and no anon/authenticated table grants.
- Queue listing, confirmation and rejection RPCs are authenticated SECURITY DEFINER functions with explicit Super Admin / State Overwatch checks.
- Citizen intake events are append-only.
- State Overwatch intake notifications are personal notifications, not broad State broadcasts.

## Geospatial limitation

The staging Commands registry has no centroid coordinates, no active boundary dataset and no polygon features. The GPS point is preserved, but an exact LGA/LCDA cannot currently be derived. The interim flow intentionally refuses to make a false automatic assignment. To restore automatic routing, acquire lawful boundary polygons, validate topology and Command/Division relationships, import a versioned dataset, and activate it only after review. When both LGA and LCDA polygons exist, the more specific LCDA polygon takes precedence.

## Staging QA

- Submit only synthetic test data.
- Verify GPS capture and accuracy on a phone.
- Verify the submission appears under Admin/State Overwatch → Citizen Reports.
- Verify address suggestions are labelled as non-GPS suggestions.
- Confirm the report to a test Command and verify the incident appears with `source='Citizen'`.
- Verify Division and Command in-app notifications.
- Verify anonymous and non-anonymous contact details remain private to the State Overwatch review queue.
- Verify duplicate/idempotent submissions and rate limits.
- Do not use the staging portal for real incidents.

## Remaining launch gates

- Authoritative/validated LGA and LCDA boundary coverage.
- CAPTCHA or equivalent public abuse prevention before production exposure; current staging has IP/phone rate limits only.
- Staging push configuration and end-to-end delivery test.
- Leaked-password protection decision.
- Full authenticated officer intake workflow QA.
- Production backup, migration review, release approval and rollback plan.
