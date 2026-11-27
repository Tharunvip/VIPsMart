/// Runtime configuration for Supabase-backed marketplace services.
class AppConfig {
  const AppConfig._();

  // Supabase
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://fyoizmrzweetgscptjgv.supabase.co',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_XEGl0c9xGhK2CeC1w3UM5g_JaW1L2Pm',
  );

  /// Authentication is local-only for this demo app; no code or email is sent.
  static const bool demoPhoneAuthEnabled = true;
  static const String demoPhoneOtp = '123456';

  /// Base URL Supabase uses when building the email confirmation / magic-link
  /// redirect. Override with the SUPABASE_REDIRECT_URL env var (e.g. the
  /// production domain). For local web dev this can be `http://localhost:XXXX`
  /// where `XXXX` is the port Flutter serves the web app on.
  static const String redirectBaseUrl = String.fromEnvironment(
    'SUPABASE_REDIRECT_URL',
    defaultValue: 'https://vipsmart.app',
  );

  /// Full URL of the in-app verification page Supabase redirect URLs point to.
  static String get verifyUrl => '$redirectBaseUrl/verify';

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
