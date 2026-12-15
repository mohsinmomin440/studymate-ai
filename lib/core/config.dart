/// Supabase connection settings. Override with --dart-define if needed.
class AppConfig {
  const AppConfig._();

  /// Shown on the Profile screen. Keep in step with `version:` in pubspec.yaml.
  static const String version = '2.6.0 (build 9)';

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://wxovlxmlzzlawyfxeatj.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_1HO8PnNXrdEqyjit6UGUSg_6FUoQS4c',
  );

  static const String authRedirectUrl = String.fromEnvironment(
    'SUPABASE_AUTH_REDIRECT_URL',
    defaultValue: 'com.studymate.ai://login-callback',
  );

  /// Google "Web application" OAuth client id (Google Cloud Console). When it
  /// is set, "Continue with Google" uses the phone's own account picker; when
  /// it is empty, it falls back to a browser sign-in page. Both are free.
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '390135470069-401kltr67c8fmtfqnp6ls26b7qsl6gtb.apps.googleusercontent.com',
  );
}
