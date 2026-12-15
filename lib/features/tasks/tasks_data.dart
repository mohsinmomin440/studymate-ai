import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/notifications.dart';
import '../../core/supabase.dart';
import '../../models/models.dart';

/// All tasks of the signed-in student, with create / update / delete.
class TasksNotifier extends AsyncNotifier<List<Task>> {
  @override
  Future<List<Task>> build() async {
    final id = ref.watch(userIdProvider);
    if (id == null) return [];
    final rows = await db
        .from('tasks')
        .select()
        .eq('user_id', id)
        .isFilter('deleted_at', null)
        .order('due_at', nullsFirst: false)
        .order('created_at', ascending: false);
    final tasks = rows.map(Task.fromMap).toList();
    _sort(tasks);
    return tasks;
  }

  List<Task> get _current => state.value ?? [];

  Future<void> add(Task task) async {
    final row = await db
        .from('tasks')
        .insert({...task.toMap(), 'user_id': uid})
        .select()
        .single();
    final created = Task.fromMap(row);
    _set([..._current, created]);
    await _syncReminder(created);
  }

  Future<void> edit(Task task) async {
    final row = await db
        .from('tasks')
        .update(task.toMap())
        .eq('id', task.id)
        .select()
        .single();
    final updated = Task.fromMap(row);
    _replace(updated);
    await _syncReminder(updated);
  }

  /// Ticks a task on or off. The UI updates at once and rolls back
  /// if the database update fails.
  Future<void> toggle(Task task) async {
    final done = !task.isCompleted;
    final optimistic = Task(
      id: task.id,
      title: task.title,
      description: task.description,
      subjectId: task.subjectId,
      priority: task.priority,
      dueAt: task.dueAt,
      isCompleted: done,
      completedAt: done ? DateTime.now() : null,
      reminder: task.reminder,
    );
    _replace(optimistic);
    try {
      await db.from('tasks').update({
        'is_completed': done,
        'completed_at': done ? DateTime.now().toUtc().toIso8601String() : null,
      }).eq('id', task.id);
      await _syncReminder(optimistic);
    } catch (_) {
      _replace(task);
      rethrow;
    }
  }

  Future<void> remove(String id) async {
    await db.from('tasks').delete().eq('id', id);
    state = AsyncData(_current.where((t) => t.id != id).toList());
    await Notifications.cancel(id);
  }

  /// Open tasks first, ordered by due date (tasks without a date last).
  static void _sort(List<Task> tasks) {
    int key(Task t) => t.dueAt?.millisecondsSinceEpoch ?? 1 << 52;
    tasks.sort((a, b) {
      if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
      return key(a).compareTo(key(b));
    });
  }

  void _set(List<Task> tasks) {
    _sort(tasks);
    state = AsyncData(tasks);
  }

  void _replace(Task task) {
    _set([for (final t in _current) t.id == task.id ? task : t]);
  }

  Future<void> _syncReminder(Task task) async {
    await Notifications.cancel(task.id);
    if (task.reminder && !task.isCompleted && task.dueAt != null) {
      await Notifications.schedule(
        key: task.id,
        title: 'Task due soon',
        body: task.title,
        at: task.dueAt!.subtract(const Duration(minutes: 30)),
      );
    }
  }
}

final tasksProvider = AsyncNotifierProvider<TasksNotifier, List<Task>>(
  TasksNotifier.new,
);
