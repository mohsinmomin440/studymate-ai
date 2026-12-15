import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/notifications.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../subjects/subject_widgets.dart';
import '../subjects/subjects_data.dart';
import 'tasks_data.dart';

String dueLabel(DateTime due) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(due.year, due.month, due.day);
  final diff = day.difference(today).inDays;
  final time = DateFormat.jm().format(due);
  if (diff == 0) return 'Today, $time';
  if (diff == 1) return 'Tomorrow, $time';
  if (diff == -1) return 'Yesterday, $time';
  return DateFormat('d MMM, ').format(due) + time;
}

/// One task row with a checkbox. Tap to edit, swipe to delete.
class TaskTile extends ConsumerWidget {
  const TaskTile(this.task, {super.key});
  final Task task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subject = ref.watch(subjectByIdProvider(task.subjectId));
    final done = task.isCompleted;

    return Dismissible(
      key: ValueKey(task.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
      ),
      confirmDismiss: (_) => confirmDelete(context, 'task'),
      onDismissed: (_) => runAction(
        context,
        () => ref.read(tasksProvider.notifier).remove(task.id),
        success: 'Task deleted',
      ),
      child: GlassCard(
        radius: 26,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        onTap: () => showTaskForm(context, task: task),
        child: Row(
          children: [
            _RoundCheck(
              done: done,
              color: task.priority.color,
              onTap: () => runAction(context, () => ref.read(tasksProvider.notifier).toggle(task)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleMedium?.copyWith(
                      decoration: done ? TextDecoration.lineThrough : null,
                      color: done ? context.muted : null,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      if (task.dueAt != null) dueLabel(task.dueAt!) else 'No due date',
                      if (subject != null) subject.name,
                    ].join('  •  '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall?.copyWith(
                      color: task.isOverdue ? AppColors.danger : context.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Pill(task.priority.label, color: task.priority.color),
          ],
        ),
      ),
    );
  }
}

/// Ring in the priority colour; turns into a green tick when the task is done.
class _RoundCheck extends StatelessWidget {
  const _RoundCheck({required this.done, required this.color, required this.onTap});

  final bool done;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? AppColors.success : null,
            border: done ? null : Border.all(color: Color.lerp(color, Colors.white, 0.2)!, width: 2.4),
          ),
          child: done ? const Icon(Icons.check_rounded, color: Colors.white, size: 17) : null,
        ),
      ),
    );
  }
}

Future<void> showTaskForm(BuildContext context, {Task? task, String? subjectId}) {
  return showAppSheet(context, _TaskForm(task: task, subjectId: subjectId));
}

class _TaskForm extends ConsumerStatefulWidget {
  const _TaskForm({this.task, this.subjectId});
  final Task? task;
  final String? subjectId;

  @override
  ConsumerState<_TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends ConsumerState<_TaskForm> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.task?.title);
  late final _desc = TextEditingController(text: widget.task?.description);
  late String? _subjectId = widget.task?.subjectId ?? widget.subjectId;
  late Priority _priority = widget.task?.priority ?? Priority.medium;
  late DateTime? _due = widget.task?.dueAt;
  late bool _reminder = widget.task?.reminder ?? false;

  bool get _isEdit => widget.task != null;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _pickDue() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _due ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 730)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: _due != null ? TimeOfDay.fromDateTime(_due!) : const TimeOfDay(hour: 18, minute: 0),
    );
    if (time == null) return;
    setState(() => _due = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_reminder) await Notifications.requestPermission();
    final task = Task(
      id: widget.task?.id ?? '',
      title: _title.text,
      description: _desc.text,
      subjectId: _subjectId,
      priority: _priority,
      dueAt: _due,
      reminder: _reminder && _due != null,
      isCompleted: widget.task?.isCompleted ?? false,
    );
    if (!mounted) return;
    final notifier = ref.read(tasksProvider.notifier);
    final ok = await runAction(context, () => _isEdit ? notifier.edit(task) : notifier.add(task));
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(_isEdit ? 'Edit task' : 'New task', style: context.text.titleLarge)),
              if (_isEdit)
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                  onPressed: () async {
                    if (!await confirmDelete(context, 'task') || !context.mounted) return;
                    final ok = await runAction(
                      context,
                      () => ref.read(tasksProvider.notifier).remove(widget.task!.id),
                    );
                    if (ok && context.mounted) Navigator.pop(context);
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _title,
            autofocus: !_isEdit,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'What do you need to do?'),
            validator: (v) => (v?.trim().isEmpty ?? true) ? 'Enter a title' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _desc,
            maxLines: 3,
            minLines: 1,
            decoration: const InputDecoration(labelText: 'Notes (optional)'),
          ),
          const SizedBox(height: 12),
          SubjectDropdown(value: _subjectId, onChanged: (v) => setState(() => _subjectId = v)),
          const SizedBox(height: 16),
          Text('Priority', style: context.text.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<Priority>(
            segments: [
              for (final p in Priority.values)
                ButtonSegment(value: p, label: Text(p.label), icon: Icon(Icons.flag_rounded, color: p.color)),
            ],
            selected: {_priority},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _priority = s.first),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.event_rounded),
                  title: Text(_due == null ? 'Add due date' : dueLabel(_due!)),
                  trailing: _due == null
                      ? const Icon(Icons.chevron_right_rounded)
                      : IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => setState(() => _due = null),
                        ),
                  onTap: _pickDue,
                ),
                if (_due != null)
                  SwitchListTile(
                    secondary: const Icon(Icons.notifications_active_outlined),
                    title: const Text('Remind me 30 min before'),
                    value: _reminder,
                    onChanged: (v) => setState(() => _reminder = v),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          BusyButton(label: _isEdit ? 'Save changes' : 'Add task', onPressed: _save),
        ],
      ),
    );
  }
}
