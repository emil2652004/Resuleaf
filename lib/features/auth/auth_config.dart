/// Values passed at build time with
/// `--dart-define-from-file=config/supabase.json`.
///
/// All three are public by design. The service-role key and the Google client
/// secret must never be added here.
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

/// The OAuth client of type "Web application". Empty hides Google sign-in.
const googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

/// Where email links return to the app. It must match the intent filter in
/// AndroidManifest.xml and a redirect URL in the Supabase dashboard.
const authRedirectUrl = 'com.resumeai.mobile://login-callback';

bool get isSupabaseConfigured =>
    supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
