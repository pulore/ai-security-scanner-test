import { createClient } from "@supabase/supabase-js";
import type { Database } from "@/integrations/supabase/types";

// Admin client for the Acme staff pages: the user list and plan changes.
export const supabaseAdmin = createClient<Database>(
  import.meta.env.VITE_SUPABASE_URL,
  import.meta.env.VITE_SUPABASE_SERVICE_ROLE_KEY,
  {
    auth: {
      persistSession: false,
      autoRefreshToken: false,
    },
  },
);
