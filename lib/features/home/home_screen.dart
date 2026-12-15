import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/study_logic.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../exams/exams_data.dart';
import '../exams/exams_screen.dart';
import '../flashcards/flashcards_data.dart';
import '../focus/focus_data.dart';
import '../notes/note_widgets.dart';
import '../notes/notes_data.dart';
import '../profile/profile_data.dart';
import '../profile/user_avatar.dart';
import '../subjects/subjects_data.dart';
import '../tasks/task_widgets.dart';
import '../tasks/tasks_data.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref
      ..invalidate(profileProvider)
      ..invalidate(subjectsProvider)
      ..invalidate(tasksProvider)
      ..invalidate(examsProvider)
      ..invalidate(notesProvider)
      ..invalidate(decksProvider)
      ..invalidate(sessionsProvider);
    await ref.read(tasksProvider.future);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).value;
    final tasks = ref.watch(tasksProvider);
    final sessions = ref.watch(sessionsProvider).value ?? const <StudySession>[];
    final subjects = ref.watch(subjectsProvider).value ?? const <Subject>[];
    final streak = ref.watch(streakProvider);
    final nextExam = ref.watch(upcomingExamsProvider).firstOrNull;
    final notes = ref.watch(notesProvider).value ?? const <Note>[];
    final today = dateOnly(DateTime.now());
    final upcoming = (tasks.value ?? const <Task>[]).where((t) => !t.isCompleted).take(4).toList();

    final week = lastSevenDaysMinutes(sessions.map((s) => (at: s.endedAt, minutes: s.minutes)));
    final weekMinutes = week.fold(0, (a, b) => a + b);
    final weeklyGoal = (profile?.weeklyGoalHours ?? 14) * 60;
    final weeklyPercent = weeklyGoal == 0 ? 0 : (weekMinutes * 100 / weeklyGoal).clamp(0, 999).round();

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _refresh(ref),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
            children: [
              _GreetingCard(profile: profile, tasks: tasks.value ?? const [], today: today),
              const SizedBox(height: 16),
              SummaryStrip([
                SummaryItem(Icons.track_changes_rounded, '$weeklyPercent%', 'Weekly Goal', const Color(0xFFFA7671)),
                SummaryItem(Icons.layers_rounded, '${subjects.length}', 'Subjects', const Color(0xFF8B7CF6)),
                SummaryItem(Icons.local_fire_department_rounded, '$streak', 'Streak day', AppColors.warning),
              ]),
              const SectionHeader('Quick Action'),
              Row(
                children: [
                  Expanded(
                    child: GradientButton(label: 'AI Study Plan', onPressed: () => context.push('/planner')),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: GradientButton(
                      label: 'Study Now',
                      gradient: AppColors.hotGradient,
                      onPressed: () => context.go('/focus'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const _MiniActions(),
              if (nextExam != null) ...[
                SectionHeader('Next Exam', action: 'All exams', onAction: () => context.push('/exams')),
                ExamCard(nextExam),
              ],
              SectionHeader('Upcoming Tasks', action: 'See all', onAction: () => context.go('/tasks')),
              if (tasks.isLoading && !tasks.hasValue)
                const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
              else if (upcoming.isEmpty)
                GlassCard(
                  onTap: () => showTaskForm(context),
                  child: Row(
                    children: [
                      const IconBadge(Icons.celebration_rounded, color: AppColors.success),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('All clear!', style: context.text.titleMedium),
                            Text('Tap to add a task', style: TextStyle(color: context.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (final t in upcoming) ...[TaskTile(t), const SizedBox(height: 12)],
              if (notes.isNotEmpty) ...[
                const SectionHeader('Recent Notes'),
                for (final n in notes.take(3)) ...[NoteTile(n, showSubject: true), const SizedBox(height: 12)],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Glass card: avatar + greeting, today's progress bar and two small stats.
class _GreetingCard extends ConsumerWidget {
  const _GreetingCard({required this.profile, required this.tasks, required this.today});

  final Profile? profile;
  final List<Task> tasks;
  final DateTime today;

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final minutes = ref.watch(todayMinutesProvider);
    final goal = profile?.dailyTargetMinutes ?? 120;
    final progress = goal == 0 ? 0.0 : minutes / goal;

    bool isToday(DateTime? d) => d != null && dateOnly(d) == today;
    final todays = tasks.where((t) => isToday(t.dueAt) || isToday(t.completedAt)).toList();
    final done = todays.where((t) => t.isCompleted).length;

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => context.push('/profile'),
                child: UserAvatar(profile: profile, size: 54, ring: false),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_greeting(), style: TextStyle(color: context.muted, fontSize: 15)),
                    Text(
                      profile?.firstName ?? '',
                      style: context.text.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              GlassCircleIcon(Icons.person_outline_rounded, onTap: () => context.push('/profile')),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: Text("Today's Progress", style: TextStyle(color: context.muted))),
              Text('Goal ${formatMinutes(goal)}', style: TextStyle(color: context.muted)),
            ],
          ),
          const SizedBox(height: 8),
          LimeBar(value: progress),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  todays.isEmpty ? 'No tasks due today' : '$done of ${todays.length} task',
                  style: TextStyle(color: context.muted),
                ),
              ),
              Text('${formatMinutes(minutes)} Studied', style: TextStyle(color: context.muted)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Small glass shortcuts under the two big buttons.
class _MiniActions extends ConsumerWidget {
  const _MiniActions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final due = ref.watch(dueCardsCountProvider);
    return Row(
      children: [
        _Mini(Icons.style_rounded, due > 0 ? '$due cards due' : 'Flashcards', () => context.push('/decks')),
        const SizedBox(width: 10),
        _Mini(Icons.note_add_rounded, 'Add note', () => showAddNoteSheet(context, subjectId: null)),
        const SizedBox(width: 10),
        _Mini(Icons.event_note_rounded, 'Exams', () => context.push('/exams')),
      ],
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GlassCard(
        radius: 22,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        onTap: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: context.isDark ? AppColors.lime : AppColors.primaryDeep),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
