// =====================================================================
//  Your Supabase connection — the ONLY file you need to edit.
//  Supabase → Project Settings → API Keys / Data API
//  (The publishable / "anon public" key is meant to be public.
//   Your data is protected by the security rules in supabase/setup.sql.
//   NEVER put the "secret" / "service_role" key here.)
// =====================================================================
window.APP_CONFIG = {
  SUPABASE_URL: 'https://uwapwgemvmgxoeogzwyr.supabase.co',
  SUPABASE_KEY: 'sb_publishable_aRo5md7ZMoXPz2MfGSNNqg_ZhTNb7B6',

  BUCKET: 'library',        // storage bucket created by setup.sql
  MAX_UPLOAD_MB: 50,        // Supabase Free plan limit per file
  STORAGE_QUOTA_GB: 1       // Supabase Free plan total storage (for the usage bar)
};
