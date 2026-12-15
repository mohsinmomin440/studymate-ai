import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_lock.dart';
import 'core/auth_service.dart';
import 'core/config.dart';
import 'core/glass.dart';
import 'core/notifications.dart';
import 'core/router.dart';
import 'core/splash.dart';
import 'core/supabase.dart';
import 'core/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Built without the .env values: show how to fix it instead of crashing.
  if (!AppConfig.isConfigured) {
    runApp(const _MissingConfigApp());
    return;
  }

  final (prefs, _, _) = await (
    SharedPreferences.getInstance(),
    Supabase.initialize(url: AppConfig.supabaseUrl, publishableKey: AppConfig.supabaseAnonKey),
    Notifications.init(),
  ).wait;

  // Fill in the Google photo for accounts that have none (runs in background).
  if (db.auth.currentSession != null) unawaited(AuthService.copyGooglePhoto());

  runApp(ProviderScope(overrides: [prefsProvider.overrideWithValue(prefs)], child: const StudyMateApp()));
}

class StudyMateApp extends ConsumerWidget {
  const StudyMateApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'StudyMate AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
      // One background behind every page (pages themselves are transparent).
      builder: (context, child) => AppBackground(
        child: SplashGate(child: AppLockGate(child: child ?? const SizedBox.shrink())),
      ),
    );
  }
}

/// Shown only to developers who forgot `--dart-define-from-file=.env`.
class _MissingConfigApp extends StatelessWidget {
  const _MissingConfigApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(28),
            child: Text(
              'Supabase is not configured.\n\n'
              'Copy .env.example to .env, fill in your keys, then run:\n'
              'flutter run --dart-define-from-file=.env',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
