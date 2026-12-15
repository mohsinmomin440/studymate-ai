import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/notifications.dart';
import '../../core/study_logic.dart';
import '../../core/supabase.dart';
import '../../models/models.dart';

/// Study sessions of the last 90 days (enough for stats and streak).
class SessionsNotifier extends AsyncNotifier<List<StudySession>> {
  @override
  Future<List<StudySession>> build() async {
    final id = ref.watch(userIdProvider);
    if (id == null) return [];
    final since = DateTime.now().subtract(const Duration(days: 90)).toUtc().toIso8601String();
    final rows = await db
        .from('study_sessions')
        .select('id, subject_id, duration_minutes, ended_at')
        .eq('user_id', id)
        .gte('ended_at', since)
        .order('ended_at', ascending: false);
    return rows.map(StudySession.fromMap).toList();
  }

  Future<void> save({
    required String? subjectId,
    required int minutes,
    required DateTime startedAt,
  }) async {
    final row = await db
        .from('study_sessions')
        .insert({
          'user_id': uid,
          'subject_id': subjectId,
          'mode': 'pomodoro',
          'duration_minutes': minutes,
          'started_at': startedAt.toUtc().toIso8601String(),
          'ended_at': DateTime.now().toUtc().toIso8601String(),
        })
        .select('id, subject_id, duration_minutes, ended_at')
        .single();
    state = AsyncData([StudySession.fromMap(row), ...(state.value ?? [])]);
  }
}

final sessionsProvider = AsyncNotifierProvider<SessionsNotifier, List<StudySession>>(
  SessionsNotifier.new,
);

final todayMinutesProvider = Provider<int>((ref) {
  final sessions = ref.watch(sessionsProvider).value ?? const [];
  final today = dateOnly(DateTime.now());
  return sessions
      .where((s) => dateOnly(s.endedAt) == today)
      .fold(0, (sum, s) => sum + s.minutes);
});

final streakProvider = Provider<int>((ref) {
  final sessions = ref.watch(sessionsProvider).value ?? const [];
  return studyStreak(sessions.map((s) => s.endedAt));
});

// ---------------------------------------------------------------------------
// Pomodoro timer
// ---------------------------------------------------------------------------

enum FocusPhase { focus, rest }

class FocusState {
  const FocusState({
    this.phase = FocusPhase.focus,
    this.focusMinutes = 25,
    this.breakMinutes = 5,
    this.remaining = const Duration(minutes: 25),
    this.endsAt,
    this.startedAt,
    this.subjectId,
  });

  final FocusPhase phase;
  final int focusMinutes;
  final int breakMinutes;
  final Duration remaining;

  /// When the running timer will finish; null while paused or idle.
  final DateTime? endsAt;

  /// When the current focus block first started; null while idle.
  final DateTime? startedAt;
  final String? subjectId;

  bool get isRunning => endsAt != null;
  bool get isIdle => startedAt == null;
  Duration get total => Duration(minutes: phase == FocusPhase.focus ? focusMinutes : breakMinutes);
  double get progress => 1 - remaining.inSeconds / total.inSeconds;

  FocusState copyWith({
    FocusPhase? phase,
    int? focusMinutes,
    int? breakMinutes,
    Duration? remaining,
    DateTime? Function()? endsAt,
    DateTime? Function()? startedAt,
    String? Function()? subjectId,
  }) {
    return FocusState(
      phase: phase ?? this.phase,
      focusMinutes: focusMinutes ?? this.focusMinutes,
      breakMinutes: breakMinutes ?? this.breakMinutes,
      remaining: remaining ?? this.remaining,
      endsAt: endsAt != null ? endsAt() : this.endsAt,
      startedAt: startedAt != null ? startedAt() : this.startedAt,
      subjectId: subjectId != null ? subjectId() : this.subjectId,
    );
  }
}

/// Pomodoro timer. Remaining time is worked out from the end time, so it
/// stays correct even if the app is in the background.
class FocusController extends Notifier<FocusState> {
  static const _notificationKey = 'focus-timer';
  Timer? _ticker;

  /// Set when a focus block finishes and is saved, so the screen can
  /// congratulate the student.
  final completed = StreamController<int>.broadcast();

  @override
  FocusState build() {
    ref.onDispose(() {
      _ticker?.cancel();
      completed.close();
    });
    return const FocusState();
  }

  void selectSubject(String? id) => state = state.copyWith(subjectId: () => id);

  void setDurations({int? focus, int? rest}) {
    if (!state.isIdle) return;
    final next = state.copyWith(focusMinutes: focus, breakMinutes: rest);
    state = next.copyWith(remaining: next.total);
  }

  void start() {
    final endsAt = DateTime.now().add(state.remaining);
    state = state.copyWith(
      endsAt: () => endsAt,
      startedAt: () => state.startedAt ?? DateTime.now(),
    );
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    Notifications.schedule(
      key: _notificationKey,
      title: state.phase == FocusPhase.focus ? 'Focus session complete 🎉' : 'Break is over',
      body: state.phase == FocusPhase.focus ? 'Great work! Time for a short break.' : 'Ready for the next session?',
      at: endsAt,
    );
  }

  void pause() {
    _ticker?.cancel();
    Notifications.cancel(_notificationKey);
    state = state.copyWith(endsAt: () => null);
  }

  /// Stops the timer. A focus block of at least 1 minute is still saved.
  Future<void> stop() async {
    final minutes = (state.total - state.remaining).inMinutes;
    final shouldSave = state.phase == FocusPhase.focus && minutes >= 1;
    final startedAt = state.startedAt;
    _reset(FocusPhase.focus);
    if (shouldSave && startedAt != null) {
      await _save(minutes, startedAt);
    }
  }

  void _tick() {
    final endsAt = state.endsAt;
    if (endsAt == null) return;
    final left = endsAt.difference(DateTime.now());
    if (left > Duration.zero) {
      state = state.copyWith(remaining: left);
      return;
    }
    if (state.phase == FocusPhase.focus) {
      final minutes = state.focusMinutes;
      final startedAt = state.startedAt ?? DateTime.now();
      _reset(FocusPhase.rest);
      _save(minutes, startedAt);
    } else {
      _reset(FocusPhase.focus);
    }
  }

  void _reset(FocusPhase phase) {
    _ticker?.cancel();
    Notifications.cancel(_notificationKey);
    final next = state.copyWith(phase: phase, endsAt: () => null, startedAt: () => null);
    state = next.copyWith(remaining: next.total);
  }

  Future<void> _save(int minutes, DateTime startedAt) async {
    try {
      await ref.read(sessionsProvider.notifier).save(
            subjectId: state.subjectId,
            minutes: minutes,
            startedAt: startedAt,
          );
      completed.add(minutes);
    } catch (e) {
      completed.addError(e);
    }
  }
}

final focusProvider = NotifierProvider<FocusController, FocusState>(FocusController.new);
