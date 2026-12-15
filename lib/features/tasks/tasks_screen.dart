import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/study_logic.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import 'task_widgets.dart';
import 'tasks_data.dart';

enum TaskFilter {
  today('Today'),
  upcoming('Upcoming'),
  overdue('Overdue'),
  done('Completed'),
  all('All');

  const TaskFilter(this.label);
  final String label;

  bool matches(Task t) {
    final today = dateOnly(DateTime.now());
    final due = t.dueAt == null ? null : dateOnly(t.dueAt!);
    return switch (this) {
      TaskFilter.today => !t.isCompleted && (due == null || !due.isAfter(today)),
      TaskFilter.upcoming => !t.isCompleted && due != null && due.isAfter(today),
      TaskFilter.overdue => t.isOverdue,
      TaskFilter.done => t.isCompleted,
      TaskFilter.all => true,
    };
  }
}

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  TaskFilter _filter = TaskFilter.today;

  @override
  Widget build(BuildContext context) {
    final tasks = ref.watch(tasksProvider);
    final all = tasks.value ?? const <Task>[];
    final pending = all.where((t) => !t.isCompleted).length;

    return Scaffold(
      appBar: heroAppBar(
        context,
        title: 'Tasks',
        subtitle: pending == 0 ? 'You are all caught up' : '$pending tasks pending',
      ),
      floatingActionButton: GradientFab(
        icon: Icons.add_rounded,
        label: 'New task',
        onPressed: () => showTaskForm(context),
      ),
      body: Column(
        children: [
          if (all.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: _ProgressCard(tasks: all),
            ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final f in TaskFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _FilterPill(
                      label: f.label,
                      count: all.where(f.matches).length,
                      selected: _filter == f,
                      onTap: () => setState(() => _filter = f),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: AsyncView(
              value: tasks,
              onRetry: () => ref.invalidate(tasksProvider),
              builder: (all) {
                final list = all.where(_filter.matches).toList();
                if (list.isEmpty) {
                  return EmptyState(
                    icon: _filter == TaskFilter.done ? Icons.inbox_rounded : Icons.task_alt_rounded,
                    title: _filter == TaskFilter.today ? 'Nothing due today 🎉' : 'No tasks here',
                    message: 'Add a task to plan your study work.',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => ref.refresh(tasksProvider.future),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => TaskTile(list[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Gradient card: how many tasks are done overall, with a ring.
class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.tasks});
  final List<Task> tasks;

  @override
  Widget build(BuildContext context) {
    final done = tasks.where((t) => t.isCompleted).length;
    final overdue = tasks.where((t) => t.isOverdue).length;
    final progress = tasks.isEmpty ? 0.0 : done / tasks.length;

    return GradientCard(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          ProgressRing(
            value: progress,
            size: 72,
            stroke: 8,
            color: Colors.white,
            trackColor: Colors.white24,
            child: Text(
              '${(progress * 100).round()}%',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Overall progress', style: TextStyle(color: Colors.white70)),
                Text(
                  '$done of ${tasks.length} done',
                  style: context.text.titleLarge?.copyWith(color: Colors.white),
                ),
                if (overdue > 0) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '⚠ $overdue overdue',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Rounded filter button; the selected one is filled with the gradient.
class _FilterPill extends StatelessWidget {
  const _FilterPill({required this.label, required this.count, required this.selected, required this.onTap});

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = context.theme.brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: selected ? AppColors.gradient : null,
          color: selected ? null : Glass.fill(dark),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? Colors.transparent : Glass.border(dark)),
        ),
        child: Text(
          '$label  $count',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: selected ? Colors.white : context.colors.onSurface,
          ),
        ),
      ),
    );
  }
}
