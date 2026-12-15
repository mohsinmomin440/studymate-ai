import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../exams/exams_data.dart';
import '../notes/notes_data.dart';
import '../tasks/tasks_data.dart';
import 'subject_widgets.dart';
import 'subjects_data.dart';

class SubjectsScreen extends ConsumerWidget {
  const SubjectsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjects = ref.watch(subjectsProvider);
    final notes = ref.watch(notesProvider).value ?? const <Note>[];
    final tasks = ref.watch(tasksProvider).value ?? const <Task>[];
    final count = subjects.value?.length ?? 0;

    return Scaffold(
      appBar: heroAppBar(
        context,
        title: 'Subjects',
        subtitle: count == 0 ? 'Organise everything you study' : '$count subjects this semester',
      ),
      floatingActionButton: GradientFab(
        icon: Icons.add_rounded,
        label: 'New subject',
        onPressed: () => showSubjectForm(context),
      ),
      body: AsyncView(
        value: subjects,
        onRetry: () => ref.invalidate(subjectsProvider),
        builder: (list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.menu_book_rounded,
              title: 'Add your first subject',
              message: 'Subjects keep your notes, tasks and exams organised.',
              actionLabel: 'Create subject',
              onAction: () => showSubjectForm(context),
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(subjectsProvider.future),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  sliver: SliverToBoxAdapter(
                    child: SummaryStrip([
                      SummaryItem(Icons.menu_book_rounded, '${list.length}', 'Subjects', AppColors.primary),
                      SummaryItem(Icons.sticky_note_2_rounded, '${notes.length}', 'Notes', AppColors.teal),
                      SummaryItem(
                        Icons.pending_actions_rounded,
                        '${tasks.where((t) => !t.isCompleted).length}',
                        'Tasks left',
                        AppColors.pink,
                      ),
                    ]),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  sliver: SliverGrid.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      childAspectRatio: 0.86,
                    ),
                    itemCount: list.length,
                    itemBuilder: (_, i) => _SubjectCard(list[i]),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Glass tile tinted with the subject's colour, with a progress bar of
/// completed tasks.
class _SubjectCard extends ConsumerWidget {
  const _SubjectCard(this.subject);
  final Subject subject;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = (ref.watch(tasksProvider).value ?? const <Task>[])
        .where((t) => t.subjectId == subject.id)
        .toList();
    final notes = (ref.watch(notesProvider).value ?? const <Note>[])
        .where((n) => n.subjectId == subject.id)
        .length;
    final nextExam = ref
        .watch(upcomingExamsProvider)
        .where((e) => e.subjectId == subject.id)
        .firstOrNull;
    final done = tasks.where((t) => t.isCompleted).length;
    final progress = tasks.isEmpty ? 0.0 : done / tasks.length;

    return GlassCard(
      padding: EdgeInsets.zero,
      onTap: () => context.push('/subject/${subject.id}'),
      child: Stack(
        children: [
          // Soft glow of the subject colour in the corner.
          Positioned(
            top: -40,
            right: -40,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [subject.color.withValues(alpha: 0.45), subject.color.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [subject.color, subject.color.withValues(alpha: 0.65)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(color: subject.color.withValues(alpha: 0.4), blurRadius: 14, offset: const Offset(0, 6)),
                        ],
                      ),
                      child: Icon(subjectIcon(subject.iconName), color: Colors.white, size: 24),
                    ),
                    const Spacer(),
                    if (nextExam != null)
                      Pill(
                        nextExam.daysLeft == 0 ? 'Today' : '${nextExam.daysLeft}d',
                        icon: Icons.event_rounded,
                        color: nextExam.daysLeft <= 3 ? AppColors.danger : subject.color,
                      ),
                  ],
                ),
                const Spacer(),
                Text(
                  subject.name,
                  style: context.text.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '$notes notes • ${tasks.length - done} tasks left',
                  style: context.text.bodySmall?.copyWith(color: context.muted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: GlowBar(value: progress, color: subject.color, height: 7)),
                    const SizedBox(width: 8),
                    Text(
                      '${(progress * 100).round()}%',
                      style: context.text.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: subject.color),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
