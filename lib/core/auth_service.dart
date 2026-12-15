import 'dart:async';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'supabase.dart';

/// All the ways a student can sign in. Every method here is free on Supabase:
///
/// * Google      – phone account picker (or browser if no client id is set)
/// * GitHub      – browser sign-in page
/// * Email code  – 6-digit code / magic link, no password needed
/// * Email + password (in auth_screens.dart)
/// * Guest       – anonymous account, can be upgraded later
class AuthService {
  const AuthService._();

  static bool _googleReady = false;

  static bool get _useNativeGoogle => AppConfig.googleWebClientId.isNotEmpty;

  /// Continue with Google. Returns false if the student closed the picker.
  static Future<bool> signInWithGoogle() async {
    if (!_useNativeGoogle) {
      return db.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: AppConfig.authRedirectUrl,
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
    }
    final idToken = await _googleIdToken();
    if (idToken == null) return false;
    await db.auth.signInWithIdToken(provider: OAuthProvider.google, idToken: idToken);
    await copyGooglePhoto();
    return true;
  }

  /// Continue with GitHub (opens the browser, comes back via deep link).
  static Future<bool> signInWithGitHub() => db.auth.signInWithOAuth(
        OAuthProvider.github,
        redirectTo: AppConfig.authRedirectUrl,
        authScreenLaunchMode: LaunchMode.externalApplication,
      );

  /// Emails a 6-digit code (and a magic link) to [email].
  static Future<void> sendEmailCode(String email) => db.auth.signInWithOtp(
        email: email,
        emailRedirectTo: AppConfig.authRedirectUrl,
      );

  static Future<void> verifyEmailCode(String email, String code) async {
    await db.auth.verifyOTP(type: OtpType.email, email: email, token: code);
  }

  /// Try the app without an account. Data is kept if the guest later links
  /// Google or adds an email.
  static Future<void> signInAsGuest() async {
    await db.auth.signInAnonymously(data: {'full_name': 'Guest'});
  }

  static bool get isGuest => db.auth.currentUser?.isAnonymous ?? false;

  /// Turns a guest account into a Google account (same user id, same data).
  static Future<bool> linkGoogle() async {
    if (!_useNativeGoogle) {
      return db.auth.linkIdentity(
        OAuthProvider.google,
        redirectTo: AppConfig.authRedirectUrl,
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
    }
    final idToken = await _googleIdToken();
    if (idToken == null) return false;
    await db.auth.linkIdentityWithIdToken(provider: OAuthProvider.google, idToken: idToken);
    return true;
  }

  /// Turns a guest account into an email account. Supabase emails a
  /// confirmation link first.
  static Future<void> linkEmail(String email) async {
    await db.auth.updateUser(UserAttributes(email: email), emailRedirectTo: AppConfig.authRedirectUrl);
  }

  static Future<void> signOut() async {
    if (_googleReady) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Not signed in with Google – nothing to do.
      }
    }
    await db.auth.signOut();
  }

  /// Older accounts were made before Google was linked, so they have no photo.
  /// Copy the Google photo into the profile, only if the student has none.
  static Future<void> copyGooglePhoto() async {
    final user = db.auth.currentUser;
    final meta = user?.userMetadata ?? const {};
    final photo = meta['avatar_url'] ?? meta['picture'];
    if (user == null || photo is! String || photo.isEmpty) return;
    try {
      await db.from('profiles').update({'avatar_url': photo}).eq('id', user.id).isFilter('avatar_url', null);
    } catch (_) {
      // Not important enough to block sign-in.
    }
  }

  /// Shows the Android account picker and returns Google's id token.
  static Future<String?> _googleIdToken() async {
    final google = GoogleSignIn.instance;
    if (!_googleReady) {
      await google.initialize(serverClientId: AppConfig.googleWebClientId);
      _googleReady = true;
    }
    try {
      final account = await google.authenticate();
      final token = account.authentication.idToken;
      if (token == null) throw const AuthException('Google did not return a sign-in token.');
      return token;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw AuthException('Google sign-in failed: ${e.description ?? e.code.name}');
    }
  }
}
