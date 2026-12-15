import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import 'splash.dart';
import 'supabase.dart';
import 'theme.dart' show prefsProvider;
import 'widgets.dart';

/// "Fingerprint lock": when it is ON, the app asks for fingerprint / face /
/// phone PIN every time it is opened, and after 30 seconds in the background.
/// It uses the phone's own lock (local_auth), so it is free and works offline.

const _prefKey = 'app_lock_enabled';
final _auth = LocalAuthentication();

class AppLockNotifier extends Notifier<bool> {
  @override
  bool build() => ref.read(prefsProvider).getBool(_prefKey) ?? false;

  /// Turns the lock on (after one successful scan) or off.
  Future<void> set(bool on) async {
    if (on) {
      if (!await _auth.isDeviceSupported()) {
        throw const AuthException('Set a screen lock (fingerprint or PIN) on your phone first.');
      }
      if (!await unlock('Confirm to turn on the app lock')) return;
    }
    await ref.read(prefsProvider).setBool(_prefKey, on);
    state = on;
  }
}

final appLockProvider = NotifierProvider<AppLockNotifier, bool>(AppLockNotifier.new);

/// Shows the phone's fingerprint / PIN prompt. Returns true when unlocked.
Future<bool> unlock(String reason) async {
  try {
    return await _auth.authenticate(localizedReason: reason, persistAcrossBackgrounding: true);
  } on LocalAuthException {
    return false;
  }
}

/// Wraps the whole app and covers it with a lock screen when needed.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate> with WidgetsBindingObserver {
  late bool _locked = ref.read(appLockProvider) && db.auth.currentSession != null;
  DateTime? _leftAt;
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Ask after the startup animation has finished.
    if (_locked) Future.delayed(SplashGate.duration, _ask);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The fingerprint dialog itself pauses the app; ignore that.
    if (_asking) return;
    if (state == AppLifecycleState.paused) {
      _leftAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final away = _leftAt == null ? Duration.zero : DateTime.now().difference(_leftAt!);
      _leftAt = null;
      final mustLock = ref.read(appLockProvider) && db.auth.currentSession != null;
      if (mustLock && away > const Duration(seconds: 30)) {
        setState(() => _locked = true);
        _ask();
      }
    }
  }

  Future<void> _ask() async {
    if (_asking) return;
    _asking = true;
    final ok = await unlock('Unlock StudyMate AI');
    _asking = false;
    if (ok && mounted) setState(() => _locked = false);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_locked)
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: AppBackground(
                child: SafeArea(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AppLogo(size: 84),
                          const SizedBox(height: 22),
                          Text('StudyMate AI is locked', style: context.text.titleLarge),
                          const SizedBox(height: 6),
                          Text(
                            'Use your fingerprint or phone PIN to continue.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: context.muted),
                          ),
                          const SizedBox(height: 26),
                          SizedBox(
                            width: 220,
                            child: GradientButton(
                              label: 'Unlock',
                              icon: Icons.fingerprint_rounded,
                              onPressed: _ask,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Used by the Profile screen's switch so errors show as a snackbar.
Future<void> toggleAppLock(BuildContext context, WidgetRef ref, bool on) =>
    runAction(context, () => ref.read(appLockProvider.notifier).set(on));

