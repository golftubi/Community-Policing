-- Align the officer roster role constraint with Command-only terminology
-- and the five approved departments.
ALTER TABLE public.officer DROP CONSTRAINT IF EXISTS officer_lnsc_role_check;
ALTER TABLE public.officer
ADD CONSTRAINT officer_lnsc_role_check CHECK (
  lnsc_role = ANY (ARRAY[
    'State Head - Admin',
    'State Head - Intelligence',
    'State Head - Operations',
    'State Head - Provost',
    'State Head - Parade',
    'Divisional Commander',
    'Deputy Divisional Commander',
    'Assistant Divisional Commander',
    'Division HOD - Admin',
    'Division HOD - Intelligence',
    'Division HOD - Operations',
    'Division HOD - Provost',
    'Division HOD - Parade',
    'Parade Instructor',
    'Corps Superintendent',
    'Deputy Corps Superintendent',
    'Command HOD - Admin',
    'Command HOD - Intelligence',
    'Command HOD - Operations',
    'Command HOD - Provost',
    'Command HOD - Parade',
    'Command Officer',
    'Assistant',
    'Field Officer - Intelligence',
    'Field Officer - Operations'
  ]::text[])
);
