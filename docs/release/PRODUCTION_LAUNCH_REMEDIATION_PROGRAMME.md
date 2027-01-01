
# Community Policing — Production Launch Preparation and Remediation Programme

Target production: https://community-policing-golf90002000-7945.vercel.app/
Production backend: ckrcqevyxbvfzeirdbbv
Working branch: qa/staging-recovery
Status: Active preparation; not a production change or launch sign-off.

## 1. Release protection

- Production remains read-only during preparation. No production code, SQL, Auth settings, secrets, Edge Functions, notification configuration, Vercel deployment, aliases or DNS changes.
- All implementation and destructive/behavioural testing occurs in isolated staging with synthetic accounts and data.
- No paid infrastructure, credits or integrations without explicit approval.
- Do not provision officer identities, appoint provisioners, or alter identity governance without the required authority and approval workflow.
- Preserve production notifications, bell, unread counters, history, VAPID credentials and push behaviour.
- No data deletion for dashboard resets. Reset reporting windows, not operational records.
- Database/RPC authorization is authoritative; frontend hiding is never a security boundary.

## 2. Owner-reported completed features — independently verify before acceptance

### GPS reporting
Owner reports GPS activation is complete for both Citizen Report and Ops Console Incident Reporting. Verify staging capture of latitude, longitude, accuracy and timestamp; explicit permission/error states; manual address fallback; authoritative Lagos boundary validation; and audit history. Keep raw GPS, written address and verified location distinct. Do not silently correct mismatches or invent coordinates.

### Incident push routing
Owner reports production incident push routing is complete. First alert wave must route by validated GPS and confirmed written address to the appropriate:
- State Overwatch (owner)
- State Intelligence Overwatch
- State Admin Overwatch
- State Operations Overwatch
- Divisional Overwatch
- Intelligence Divisional Overwatch
- Admin Divisional Overwatch
- Operations Divisional Overwatch
- Command Overwatch
- Intelligence Command Overwatch
- Admin Command Overwatch
- Operations Command Overwatch

Recipient resolution must use protected active role assignments and canonical Division/Command IDs, never display labels, client-supplied recipients, email patterns or a global user_id='all' bypass. Resolve GPS against authoritative Lagos State → Division → Command boundaries and independently confirm the written address. If they disagree, mark routing as needs_location_review; do not silently route to the wrong command. Keep lock-screen content generic and sensitive details behind sign-in. Deduplicate recipients/devices and record delivery decisions.

Owner-supplied Command/Division examples to validate against an authoritative official directory:
- Ajeromi-Ifelodun → Badagry Division
- Ojodu → Ikeja Division
- Yaba → Lagos Island Division
- Ibeju-Lekki → Epe Division
- Ijede → Ikorodu Division
- Arowo Command → Badagry Division (explicitly verify this mapping before release)

This list is not a complete official directory. Store canonical IDs and parent foreign keys, not free-text authorization.

## 3. Authority hierarchy and least privilege

Only State Overwatch has global cross-State, cross-Division, cross-Command and cross-department access. Generic role='admin' must never grant global authority. Separate account type, official rank, authority level, department and geographic assignment.

| Level | Principal | Geography | Department scope |
|---|---|---|---|
| State/HQ | State Overwatch / Command Center | All Lagos State | All departments |
| State/HQ | State Admin / Operations / Intelligence Head | State | Own department only |
| Division | Divisional Overwatch | Assigned Division | All departments in that Division |
| Division | Divisional Admin / Operations / Intelligence Head | Assigned Division | Own department only |
| Command | Command Overwatch | Assigned Command | All departments in that Command |
| Command | Command Admin / Operations / Intelligence Head | Assigned Command | Own department only |
| Field | Individual field officer | Own verified assignment and assigned records | Minimum approved actions |

Field officers have the lowest privilege and individual accounts linked to verified personnel records. Default field actions: submit incident reports; register a case only if a separately approved workflow permits it; follow up only on explicitly assigned/shared records. No broad roster, intelligence, surveillance, case-file, occurrence-book, audit, fleet, admin or command-wide access by default. Evidence submission is not implied by incident reporting.

### Menu and route rules
Primary tabs: Overwatch, Incidents, Operations, Case Files, Intelligence, Surveillance, Crime Analysis. Every nested tab, API, RPC, export and direct route must obey the same State/Division/Command and department scope.

- Intelligence and Operations principals must not access Admin anywhere in the application frame, direct URLs, API/RPC or exports.
- Division tab hidden at Division and Command levels.
- Command tab hidden at Command level.
- Division-level users see only Commands belonging to their Division.
- Command-level users see only their own Command.
- Officer Roster: State Overwatch sees State-wide; Division sees its Division only; Command sees its Command only.
- Overwatch can span departments only inside its assigned geography, except State Overwatch.

### Promotion, transfer and officer lifecycle
Promotion changes official rank only after verified approval; it does not automatically grant application privileges. Any authority change requires a separate approved scope assignment. Record current/proposed rank, supporting reference, approver, effective date, reason and immutable audit event. Prevent self-approval. Transfers atomically revoke old geography and grant new geography only after approval. Suspension, demotion, exit or restriction must disable writes and revoke sessions as required. Clients must never directly update role, authority, department, division, command, officer link, read_only, rank or account status. Historical records retain creation-time attribution/scope snapshots where evidentiary integrity requires them.

## 4. Dashboard daily reset semantics

Owner requests Daily SitRep, Active Incidents, Active Cases and Recent Incidents to reset daily.

Safe interpretation:
- Daily SitRep and counts of new incidents/cases are date-windowed to the current Lagos local calendar day and naturally start at zero at 00:00.
- Recent Incidents defaults to current-day feed; scoped historical search remains available.
- Active Incidents and Active Cases must remain truthful counts of currently open/unresolved records. Do not zero still-open work at midnight.
- If the owner intends those two cards to show only records created today, label them “Opened today”, not “Active”; confirm before implementation.
- Never delete incidents/cases or erase audit history to reset dashboard counters.

## 5. Cross-platform PWA and Web Push

Recovered source indicates React 18 + Vite 6, Supabase backend, existing manifest, service worker, client push module, 192/512 icons, Apple touch icon and badge icon. Existing VAPID Web Push infrastructure must be preserved until a replacement passes all tests.

Production read-only audit observed configured VAPID key fields, push enabled, active send-push Edge Function version 3, notification insert trigger and generic lock-screen payloads. The Edge Function has JWT verification disabled but performs a shared-secret check in its handler; review secret entropy, rotation, replay protection, rate limits and recipient validation before release. Never expose private VAPID/service-role credentials or copy production secrets to staging.

Acceptance:
- Android Chrome: install, permission, foreground/background/closed push.
- iOS/iPadOS 16.4+: add to Home Screen, launch installed web app, enable notifications from installed app, foreground/background/closed push.
- Safari tab alone on iOS is not an eligible installed-web-app push context; show clear instructions and unsupported-version/browser messaging.
- Multiple devices per user; subscription ownership/RLS; renewals; sign-out release; expired endpoint cleanup; duplicate suppression; partial delivery/failure tracking.
- Notification click focuses existing app or opens the correct deep link.
- Preserve notification bell, unread counters, mark-read persistence and existing notification records.
- Never include incident names, addresses, coordinates, personal data or intelligence in lock-screen payload.
- Test real Android and iPhone devices; emulator-only tests are insufficient.
- Document Android/iPhone installation and limitations.

Staging push is not configured. The earlier staging notification list/Realtime changes do not constitute background push configuration. Do not claim staging push passes until the complete stack is independently tested.

## 6. Critical remediation backlog

### P0 — Profile privilege escalation
Production audit found authenticated UPDATE grants on all profiles columns, including role, police_role, access_scope, read_only, department and geographic assignments. There is no profile trigger to block self-promotion. The current private.is_admin helper trusts profiles.role='admin'.

Required in staging first:
- Revoke direct client UPDATE on profiles from anon/authenticated.
- Keep self-read minimal; all authority/profile changes use narrow trusted RPCs or server-side operations.
- Implement protected authority model and a protected unique State Overwatch registry.
- Validate auth.uid(), active linked personnel, read_only=false, geography, department, delegation and separation of duties.
- Use SECURITY DEFINER only where necessary, empty fixed search_path, schema-qualified references, minimal EXECUTE grants, append-only audit.
- Test direct PostgREST UPDATE, self-promotion, role forgery, user_metadata/JWT tampering, cross-scope promotion, read_only bypass and stale sessions.
- Do not use generic role='admin' as global authority.

### P1 — Citizen privacy
Anonymous get_citizen_summary(phone) returns identifying/account information. Replace with enumeration-resistant verification, data minimization and rate limits. Do not return display name, points, report count or account status to anonymous callers. Avoid errors that reveal whether a phone number exists.

### P1 — Public report abuse
Review anonymous report RPCs and direct insert paths. Add server-side rate limits, payload bounds, idempotency, abuse monitoring and appropriate CAPTCHA/verified challenge. Client must not set trusted identity, geography, severity, routing outcome, delivery status or privileged fields.

### P1 — Privileged functions and push webhook
Inventory every SECURITY DEFINER function, EXECUTE grant, search_path, owner and dynamic SQL. Review send-push webhook authentication, strong secret, rotation, replay protection, payload size, rate limits, arbitrary-recipient injection and logs. Keep service-role and VAPID private keys server-only.

### P1 — Authentication
Supabase advisor reports leaked-password protection disabled. Verify supported configuration, enable in staging and test; review MFA for privileged users, session lifetime/revocation, recovery, email confirmation and lockout. Never use user-editable metadata for authorization.

### P2 — Database integrity/performance
Review all exposed tables, views, RPCs and storage policies. Validate foreign-key scope chains, notification audience metadata, occurrence-book hash-chain and evidence immutability. Review advisor warnings and add only justified indexes; do not drop unused indexes without workload evidence. Verify storage inventory, retention, backup/PITR and recovery.

## 7. Operational QA
Use synthetic accounts for State Overwatch, State department heads, Divisional Overwatch/department heads, Command Overwatch/department heads, field officer, read-only and suspended officer, plus citizen reporter. Test:
- Login/logout, recovery, expiry, suspension and session revocation.
- Every tab, nested route, direct URL, API/RPC and export restriction.
- Cross-State, cross-Division, cross-Command and cross-department negative access.
- GPS capture, written address validation, routing, assignment and audit.
- Case registration, case-file scope, intelligence/surveillance restrictions and evidence chain.
- Officer roster filtering, promotion, transfer and suspension.
- In-app notifications, unread count, mark-read, Realtime and Web Push.
- Daily dashboard boundaries, midnight, month/year end and late-arriving reports.
- Search, pagination, attachments, mobile layout, offline/error states, duplicate submissions and concurrency.

## 8. Source/build/deployment recovery
GitHub main currently contains only the initial README; recovered application source is on qa/staging-recovery. A recent QA preview build failed with Vite build exit code 127; this is not the currently live production deployment. Identify the exact source/build artifact for live production before any release. Reconcile Vercel root directory, package scripts, lockfile and environment variable names. Add repeatable CI build, tests and preview checks. Never point production at staging branch or staging Supabase.

## 9. Release gates
No launch recommendation until:
1. P0 profile authorization fixed and negative-tested.
2. P1 citizen privacy, public intake, webhook and auth controls fixed or formally risk-accepted.
3. Full role/department/geography matrix passes.
4. GPS/address reconciliation and notification routing pass all hierarchy tests.
5. Android and real iOS Home Screen push tests pass.
6. Dashboard semantics are confirmed and date-window tests pass without data deletion.
7. Promotion/transfer/suspension lifecycle passes.
8. Production source/build artifact is reproducible.
9. Backup/restore and rollback procedures are tested.
10. No unresolved critical/high defect remains without explicit owner risk acceptance.

## 10. Execution order
1. Preserve production baseline and deployment/source evidence.
2. Fix P0 profile authorization in isolated staging.
3. Implement and test hierarchical authorization and all UI/API scopes.
4. Implement officer lifecycle and promotion workflow.
5. Verify GPS-to-boundary-to-address routing and recipients.
6. Configure and test staging push with synthetic credentials.
7. Confirm dashboard semantics; implement daily date windows.
8. Complete operational, privacy, abuse, performance and device QA.
9. Produce release-candidate report and separate production promotion/rollback plan for explicit approval.

## 11. Status at start of programme
- GPS reporting: owner reports complete; independent verification pending.
- Hierarchical incident push: owner reports complete; routing/recipient verification pending.
- Production Web Push: configured/active; security and end-to-end device tests pending.
- Staging push: not configured.
- Staging notification list/Realtime: changes applied; manual runtime tests pending.
- Role hierarchy: design documentation exists; full enforcement/QA not signed off.
- Officer identity governance: staging groundwork exists; no officer identities provisioned.
- Promotion workflow: not implemented.
- Daily dashboard reset: safe semantics defined above; owner confirmation needed if active items should disappear at midnight.
- Division/Command navigation and roster scoping: requirements captured; implementation/negative tests pending.
- Production profile authorization: P0 issue observed; no production changes made.
- Citizen lookup privacy and public-report abuse controls: P1 review/remediation pending.
- Leaked-password protection: advisor finding; remediation pending.
- Production source reproducibility: not established.
- Launch recommendation: NO-GO until release gates pass.

No production change is authorized by this document.
