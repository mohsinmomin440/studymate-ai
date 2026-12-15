import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../exams/exams_data.dart';
import '../exams/exams_screen.dart';
import '../notes/note_widgets.dart';
import '../notes/notes_data.dart';
import '../tasks/task_widgets.dart';
import '../tasks/tasks_data.dart';
import 'subject_widgets.dart';
import 'subjects_data.dart';

class SubjectDetailScreen extends ConsumerWidget {
  const SubjectDetailScreen({super.key, required this.subjectId});
  final String subjectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subject = ref.watch(subjectByIdProvider(subjectId));
    if (subject == null) {
      return Scaffold(
        appBar: AppBar(),
        body: ref.watch(subjectsProvider).isLoading
            ? const Center(child: CircularProgressIndicator())
            : const EmptyState(
                icon: Icons.search_off_rounded,
                title: 'Subject not found',
                message: 'It may have been deleted.',
              ),
      );
    }

    return DefaultTabController(
      length: 3,
      child: Builder(builder: (context) {
        return Scaffold(
          appBar: AppBar(
            actions: [
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => showSubjectForm(context, subject: subject),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () async {
                  if (!await confirmDelete(context, '"${subject.name}"') || !context.mounted) return;
                  final ok = await runAction(
                    context,
                    () => ref.read(subjectsProvider.notifier).remove(subject.id),
                    success: 'Subject deleted',
                  );
                  if (ok && context.mounted) context.pop();
                },
              ),
            ],
          ),
          floatingActionButton: _AddButton(subjectId: subject.id),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: _SubjectHeader(subject: subject),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: GlassCard(
                  radius: 18,
                  padding: const EdgeInsets.all(4),
                  child: TabBar(
                    dividerColor: Colors.transparent,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(
                      color: subject.color,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    labelColor: Colors.white,
                    unselectedLabelColor: context.muted,
                    labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                    tabs: const [Tab(text: 'Notes', height: 40), Tab(text: 'Tasks', height: 40), Tab(text: 'Exams', height: 40)],
                  ),
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _NotesTab(subjectId: subject.id),
                    _TasksTab(subjectId: subject.id),
                    _ExamsTab(subjectId: subject.id),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

/// The add button changes with the selected tab.
class _AddButton extends StatefulWidget {
  const _AddButton({required this.subjectId});
  final String subjectId;

  @override
  State<_AddButton> createState() => _AddButtonState();
}

class _AddButtonState extends State<_AddButton> {
  TabController? _tabs;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tabs?.removeListener(_update);
    _tabs = DefaultTabController.of(context)..addListener(_update);
  }

  void _update() => setState(() {});

  @override
  void dispose() {
    _tabs?.removeListener(_update);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (label, action) = switch (_tabs?.index ?? 0) {
      0 => ('Add note', () => showAddNoteSheet(context, subjectId: widget.subjectId)),
      1 => ('Add task', () => showTaskForm(context, subjectId: widget.subjectId)),
      _ => ('Add exam', () => showExamForm(context, subjectId: widget.subjectId)),
    };
    return GradientFab(icon: Icons.add_rounded, label: label, onPressed: action);
  }
}

/// Header card in the subject's own colour with counts and task progress.
class _SubjectHeader extends ConsumerWidget {
  const _SubjectHeader({required this.subject});
  final Subject subject;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = (ref.watch(notesProvider).value ?? const <Note>[]).where((n) => n.subjectId == subject.id).length;
    final tasks = (ref.watch(tasksProvider).value ?? const <Task>[]).where((t) => t.subjectId == subject.id).toList();
    final exams = (ref.watch(examsProvider).value ?? const <Exam>[]).where((e) => e.subjectId == subject.id).length;
    final done = tasks.where((t) => t.isCompleted).length;
    final progress = tasks.isEmpty ? 0.0 : done / tasks.length;

    Widget count(String value, String label) => Expanded(
          child: Column(
            children: [
              Text(value, style: context.text.titleLarge?.copyWith(color: Colors.white)),
              Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [subject.color, Color.lerp(subject.color, AppColors.pink, 0.45)!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(color: subject.color.withValues(alpha: 0.40), blurRadius: 26, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                ),
                child: Icon(subjectIcon(subject.iconName), color: Colors.white, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(subject.name, style: context.text.headlineSmall?.copyWith(color: Colors.white)),
                    if (subject.description.isNotEmpty)
                      Text(
                        subject.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white70),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(children: [count('$notes', 'Notes'), count('${tasks.length}', 'Tasks'), count('$exams', 'Exams')]),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    color: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.25),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${(progress * 100).round()}% done',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NotesTab extends ConsumerWidget {
  const _NotesTab({required this.subjectId});
  final String subjectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncView(
      value: ref.watch(notesProvider),
      onRetry: () => ref.invalidate(notesProvider),
      builder: (all) {
        final notes = all.where((n) => n.subjectId == subjectId).toList();
        if (notes.isEmpty) {
          return const EmptyState(
            icon: Icons.note_alt_outlined,
            title: 'No notes yet',
            message: 'Write a note or upload a PDF. AI will summarise it and make flashcards.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          itemCount: notes.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) => NoteTile(notes[i]),
        );
      },
    );
  }
}

class _TasksTab extends ConsumerWidget {
  const _TasksTab({required this.subjectId});
  final String subjectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncView(
      value: ref.watch(tasksProvider),
      onRetry: () => ref.invalidate(tasksProvider),
      builder: (all) {
        final tasks = all.where((t) => t.subjectId == subjectId).toList();
        if (tasks.isEmpty) {
          return const EmptyState(
            icon: Icons.task_alt_rounded,
            title: 'No tasks yet',
            message: 'Add assignments and study tasks for this subject.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          itemCount: tasks.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) => TaskTile(tasks[i]),
        );
      },
    );
  }
}

class _ExamsTab extends ConsumerWidget {
  const _ExamsTab({required this.subjectId});
  final String subjectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncView<List<Exam>>(
      value: ref.watch(examsProvider),
      onRetry: () => ref.invalidate(examsProvider),
      builder: (all) {
        final exams = all.where((e) => e.subjectId == subjectId).toList();
        if (exams.isEmpty) {
          return const EmptyState(
            icon: Icons.event_note_rounded,
            title: 'No exams yet',
            message: 'Add an exam date to get a countdown.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          itemCount: exams.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) => ExamCard(exams[i]),
        );
      },
    );
  }
}
