import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Shortcut to the initialised Supabase client.
SupabaseClient get db => Supabase.instance.client;

/// Id of the signed-in user. Throws if nobody is signed in, so data is never
/// written under a fake or shared user id.
String get uid {
  final id = db.auth.currentUser?.id;
  if (id == null) throw const AuthException('Please sign in again.');
  return id;
}

/// Emits whenever the user signs in or out.
final authStateProvider = StreamProvider<AuthState>(
  (ref) => db.auth.onAuthStateChange,
);

/// The signed-in user's id. Data providers watch this, so they reload
/// automatically when the account changes and clear on sign-out.
final userIdProvider = Provider<String?>((ref) {
  ref.watch(authStateProvider);
  return db.auth.currentUser?.id;
});

/// Turns any exception into a short message that can be shown to a student.
String friendlyError(Object error) {
  if (error is AuthException) return error.message;
  if (error is PostgrestException) {
    if (error.code == '23505') return 'This item already exists.';
    if (error.code == '42501') return 'You do not have permission for this.';
    return error.message;
  }
  if (error is StorageException) return error.message;
  if (error is FunctionException) {
    final details = error.details;
    if (details is Map && details['error'] is Map) {
      final message = details['error']['message'];
      if (message is String && message.isNotEmpty) return message;
    }
    if (error.status == 429) {
      return 'Too many AI requests. Please wait a minute and try again.';
    }
    return 'AI service failed (${error.status}). Please try again.';
  }
  if (error is SocketException || error is TimeoutException) {
    return 'No internet connection. Please check your network.';
  }
  final text = error.toString();
  if (text.contains('SocketException') || text.contains('ClientException')) {
    return 'No internet connection. Please check your network.';
  }
  return 'Something went wrong. Please try again.';
}
