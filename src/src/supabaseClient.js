import { createClient } from '@supabase/supabase-js';

const supabaseUrl = import.meta.env.VITE_SUPABASE_URL;
const supabaseAnonKey = import.meta.env.VITE_SUPABASE_ANON_KEY;

if (!supabaseUrl || !supabaseAnonKey) {
  throw new Error('Missing staging Supabase configuration.');
}

if (supabaseUrl !== 'https://lyehnkjstbdvpkikvgfm.supabase.co') {
  throw new Error('Only the approved staging Supabase project is permitted.');
}

export const supabase = createClient(supabaseUrl, supabaseAnonKey);
