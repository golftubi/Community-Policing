# Community Policing — Isolated QA Recovery

Recovered application source from the non-production Vercel deployment.

## QA isolation
- Branch: qa/staging-recovery
- Production main branch remains untouched.
- Supabase staging project: https://lyehnkjstbdvpkikvgfm.supabase.co
- Production credentials must never be added to this branch.
- Never deploy this branch to production.

## Setup
The Vite application is located in src/.

Install dependencies:
npm install

Build:
npm run build

Required environment variables:
VITE_SUPABASE_URL
VITE_SUPABASE_ANON_KEY

Use only the dedicated staging Supabase project's URL and publishable/anon key.

This is a deployment-source recovery, not a verified complete original development repository. The original lockfile, migrations, tests and historical Git history were not recovered.
