import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/notifications.dart';
import '../../core/study_logic.dart';
import '../../core/supabase.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../subjects/subjects_data.dart';
import 'focus_data.dart';

/// Short study tips shown in the "AI Study Tip" card (one per day).
const _tips = [
  'Break a big chapter into small parts. Finish one part per focus session.',
  'After each session, write 3 key points from memory. It doubles what you remember.',
  'Study your weakest subject first, when your mind is fresh.',
  'Teach the topic to an imaginary friend. If you get stuck, that is what to revise.',
  'Keep your phone in another room during focus time.',
  'Use flashcards for definitions and formulas – a few minutes every day beats one long night.',
  'Take the short break seriously: stand up, drink water, look away from the screen.',
];

class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key});

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen> {
  StreamSubscription<int>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = ref.read(focusProvider.notifier).completed.stream.listen(
      (minutes) {
        if (mounted) showSnack(context, 'Saved $minutes min of focus. Great work! 🎉');
      },
      onError: (Object e) {
        if (mounted) showSnack(context, friendlyError(e), error: true);
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  String _clock(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final focus = ref.watch(focusProvider);
    final controller = ref.read(focusProvider.notifier);
    final subjects = ref.watch(subjectsProvider).value ?? const <Subject>[];
    final subject = subjects.where((s) => s.id == focus.subjectId).firstOrNull;
    final today = dateOnly(DateTime.now());
    final sessionsToday = (ref.watch(sessionsProvider).value ?? const <StudySession>[])
        .where((s) => dateOnly(s.endedAt) == today)
        .length;
    final isFocus = focus.phase == FocusPhase.focus;
    final status = focus.isRunning
        ? (isFocus ? 'Focus Mode (Session Running)' : 'Break time ☕')
        : (focus.isIdle ? 'Ready to focus' : 'Paused');

    Future<void> playPause() async {
      if (focus.isRunning) {
        controller.pause();
      } else {
        await Notifications.requestPermission();
        controller.start();
      }
    }

    return Scaffold(
      appBar: heroAppBar(context, title: subject?.name ?? 'Focus', subtitle: status),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 32),
        children: [
          GlassCard(
            radius: 34,
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 26),
            child: Column(
              children: [
                LimeBar(value: focus.progress),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: Text('Session Progress', style: TextStyle(color: context.muted))),
                    Text('$sessionsToday completed', style: TextStyle(color: context.muted)),
                  ],
                ),
                const SizedBox(height: 34),
                Text(isFocus ? 'Study time' : 'Break', style: TextStyle(color: context.muted, fontSize: 16)),
                Text(
                  _clock(focus.remaining),
                  style: context.text.displaySmall?.copyWith(
                    fontSize: 64,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 26),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GlassCircleIcon(
                      Icons.stop_rounded,
                      size: 58,
                      iconSize: 26,
                      onTap: focus.isIdle ? null : () => controller.stop(),
                    ),
                    const SizedBox(width: 22),
                    _PlayButton(running: focus.isRunning, onTap: playPause),
                    const SizedBox(width: 22),
                    GlassCircleIcon(
                      Icons.restart_alt_rounded,
                      size: 58,
                      iconSize: 26,
                      // Cycle through 25 → 45 → 60 → 15 minutes while idle.
                      onTap: !focus.isIdle
                          ? null
                          : () {
                              const options = [15, 25, 45, 60];
                              final i = options.indexOf(focus.focusMinutes);
                              controller.setDurations(focus: options[(i + 1) % options.length]);
                            },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  focus.isIdle ? 'Stop · Start · Change time' : (isFocus ? 'Stop & save' : 'Skip break'),
                  style: context.text.bodySmall?.copyWith(color: context.muted),
                ),
              ],
            ),
          ),
          const SectionHeader('Current Focus'),
          GlassCard(
            radius: 26,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(subject?.name ?? 'General study', style: context.text.titleMedium),
                const SizedBox(height: 2),
                Text(
                  '${focus.focusMinutes} min focus session. Pick a subject below.',
                  style: context.text.bodySmall?.copyWith(color: context.muted),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Pill('${focus.focusMinutes} min', color: AppColors.teal),
                    Pill(isFocus ? 'Deep Work' : 'Break', color: AppColors.purple),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('General'),
                      selected: focus.subjectId == null,
                      onSelected: (_) => controller.selectSubject(null),
                    ),
                    for (final s in subjects)
                      ChoiceChip(
                        label: Text(s.name),
                        selected: focus.subjectId == s.id,
                        onSelected: (_) => controller.selectSubject(s.id),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GradientCard(
            padding: const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF0E3F4A).withValues(alpha: 0.55),
                  ),
                  child: const Icon(Icons.auto_awesome_outlined, color: Colors.white),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('AI Study Tip', style: context.text.titleMedium?.copyWith(color: Colors.white)),
                      const SizedBox(height: 4),
                      Text(
                        _tips[DateTime.now().day % _tips.length],
                        style: const TextStyle(color: Colors.white, height: 1.4, fontSize: 15),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Big round play button: deep blue with a teal / lime shine.
class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.running, required this.onTap});

  final bool running;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 96,
        height: 96,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            center: Alignment(0.45, -0.45),
            radius: 1.0,
            colors: [Color(0xFFC6E3AE), Color(0xFF84B3AC), Color(0xFF1D6C97)],
            stops: [0, 0.4, 1],
          ),
          boxShadow: [
            BoxShadow(color: const Color(0xFF1D6C97).withValues(alpha: 0.6), blurRadius: 26, offset: const Offset(0, 10)),
          ],
        ),
        child: Icon(running ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white, size: 52),
      ),
    );
  }
}
