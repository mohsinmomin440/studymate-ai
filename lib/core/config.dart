/// App settings. The Supabase and Google values are NOT stored in the code:
/// they come from the git-ignored `.env` file at build time:
///
///   flutter run --dart-define-from-file=.env
///   flutter build apk --release --dart-define-from-file=.env
///
/// See `.env.example` for the keys.
class AppConfig {
  const AppConfig._();

  /// Shown on the Profile screen. Keep in step with `version:` in pubspec.yaml.
  static const String version = '2.6.1 (build 10)';

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  static const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static const String authRedirectUrl = String.fromEnvironment(
    'SUPABASE_AUTH_REDIRECT_URL',
    defaultValue: 'com.studymate.ai://login-callback',
  );

  /// Google "Web application" OAuth client id (Google Cloud Console). When it
  /// is set, "Continue with Google" uses the phone's own account picker; when
  /// it is empty, it falls back to a browser sign-in page.
  static const String googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  /// False when the app was built without the .env values.
  static bool get isConfigured => supabaseUrl.startsWith('https://') && supabaseAnonKey.isNotEmpty;
}
