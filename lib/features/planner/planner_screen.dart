import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/ai_service.dart';
import '../../core/study_logic.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../exams/exams_data.dart';
import '../subjects/subjects_data.dart';
import '../tasks/tasks_data.dart';
import 'planner_data.dart';

class PlannerScreen extends ConsumerStatefulWidget {
  const PlannerScreen({super.key});

  @override
  ConsumerState<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends ConsumerState<PlannerScreen> {
  /// A generated plan waiting for the student to save or discard it.
  ({String title, List<PlanBlock> blocks, bool weekly, double hours})? _draft;
  bool _showForm = false;

  @override
  Widget build(BuildContext context) {
    final plan = ref.watch(planProvider);
    final draft = _draft;

    Widget body;
    if (draft != null) {
      body = _PlanView(
        title: draft.title,
        blocks: draft.blocks,
        footer: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => _draft = null),
                child: const Text('Discard'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: BusyButton(
                label: 'Save plan',
                onPressed: () async {
                  final ok = await runAction(
                    context,
                    () => ref.read(planProvider.notifier).save(
                          title: draft.title,
                          weekly: draft.weekly,
                          dailyHours: draft.hours,
                          blocks: draft.blocks,
                        ),
                    success: 'Plan saved',
                  );
                  if (ok && mounted) {
                    setState(() {
                      _draft = null;
                      _showForm = false;
                    });
                  }
                },
              ),
            ),
          ],
        ),
      );
    } else {
      body = AsyncView(
        value: plan,
        onRetry: () => ref.invalidate(planProvider),
        builder: (saved) {
          if (saved == null || _showForm) {
            return _PlanForm(
              onGenerated: (d) => setState(() => _draft = d),
              onCancel: saved == null ? null : () => setState(() => _showForm = false),
            );
          }
          return _PlanView(
            title: saved.title,
            subtitle: 'Created ${DateFormat('d MMM').format(saved.createdAt)}',
            blocks: saved.blocks,
            onToggle: (b) => runAction(context, () => ref.read(planProvider.notifier).toggle(b)),
            footer: OutlinedButton.icon(
              onPressed: () => setState(() => _showForm = true),
              icon: const Icon(Icons.auto_awesome_rounded),
              label: const Text('Make a new plan'),
            ),
          );
        },
      );
    }

    return Scaffold(
      appBar: heroAppBar(context, title: 'AI Study Planner', subtitle: 'Let AI create your study schedule'),
      body: body,
    );
  }
}

class _PlanForm extends ConsumerStatefulWidget {
  const _PlanForm({required this.onGenerated, this.onCancel});
  final void Function(({String title, List<PlanBlock> blocks, bool weekly, double hours})) onGenerated;
  final VoidCallback? onCancel;

  @override
  ConsumerState<_PlanForm> createState() => _PlanFormState();
}

class _PlanFormState extends ConsumerState<_PlanForm> {
  double _hours = 3;
  bool _weekly = true;
  final _goal = TextEditingController();
  final _weak = <String>{};

  @override
  void dispose() {
    _goal.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final subjects = ref.read(subjectsProvider).value ?? const <Subject>[];
    final tasks = ref.read(tasksProvider).value ?? const <Task>[];
    final exams = ref.read(upcomingExamsProvider);
    final names = {for (final s in subjects) s.id: s.name};

    await runAction(context, () async {
      final res = await AiService.studyPlan(
        dailyHours: _hours,
        weekly: _weekly,
        goal: _goal.text.trim().isEmpty ? 'Balanced exam preparation' : _goal.text.trim(),
        subjects: subjects.map((s) => s.name).toList(),
        weakSubjects: _weak.toList(),
        pendingTasks: [
          for (final t in tasks.where((t) => !t.isCompleted).take(25))
            [
              t.title,
              if (names[t.subjectId] != null) '(${names[t.subjectId]})',
              if (t.dueAt != null) 'due ${DateFormat('d MMM').format(t.dueAt!)}',
            ].join(' '),
        ],
        upcomingExams: [
          for (final e in exams.take(15))
            '${e.title} (${names[e.subjectId] ?? e.subjectName}) on ${DateFormat('EEE d MMM').format(e.examAt)}',
        ],
      );
      widget.onGenerated((title: res.title, blocks: res.blocks, weekly: _weekly, hours: _hours));
    });
  }

  @override
  Widget build(BuildContext context) {
    final subjects = ref.watch(subjectsProvider).value ?? const <Subject>[];
    final examCount = ref.watch(upcomingExamsProvider).length;
    final taskCount = (ref.watch(tasksProvider).value ?? const <Task>[]).where((t) => !t.isCompleted).length;

    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 10),
          child: Text(text, style: TextStyle(color: context.muted, fontSize: 15, fontWeight: FontWeight.w600)),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 32),
      children: [
        GlassCard(
          radius: 34,
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              label('What do you want to study?'),
              TextField(
                controller: _goal,
                decoration: const InputDecoration(hintText: 'e.g. Prepare for DBMS exam'),
              ),
              label('Available Time'),
              DropdownButtonFormField<double>(
                initialValue: _hours,
                icon: const Icon(Icons.expand_circle_down_outlined),
                items: [
                  for (var h = 1.0; h <= 10; h += 0.5)
                    DropdownMenuItem(value: h, child: Text('${formatMinutes((h * 60).round())}/day')),
                ],
                onChanged: (v) => setState(() => _hours = v ?? _hours),
              ),
              label('Plan For'),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _CheckChip(label: 'Today', selected: !_weekly, onTap: () => setState(() => _weekly = false)),
                  _CheckChip(label: 'This Week', selected: _weekly, onTap: () => setState(() => _weekly = true)),
                ],
              ),
              if (subjects.isNotEmpty) ...[
                label('Weak Subjects (extra revision)'),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final s in subjects)
                      _CheckChip(
                        label: s.name,
                        selected: _weak.contains(s.name),
                        onTap: () => setState(() => _weak.contains(s.name) ? _weak.remove(s.name) : _weak.add(s.name)),
                      ),
                  ],
                ),
              ],
              label('AI will use'),
              Text(
                '${subjects.length} subjects  •  $taskCount open tasks  •  $examCount upcoming exams',
                style: context.text.bodyMedium,
              ),
              const SizedBox(height: 26),
              BusyButton(label: 'Generate Schedule', onPressed: _generate),
            ],
          ),
        ),
        if (widget.onCancel != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TextButton(onPressed: widget.onCancel, child: const Text('Back to my current plan')),
          ),
      ],
    );
  }
}

/// A plan grouped by day.
class _PlanView extends ConsumerWidget {
  const _PlanView({
    required this.title,
    required this.blocks,
    required this.footer,
    this.subtitle,
    this.onToggle,
  });

  final String title;
  final String? subtitle;
  final List<PlanBlock> blocks;
  final Widget footer;
  final void Function(PlanBlock)? onToggle;

  static const _typeStyle = {
    'study': (Icons.menu_book_rounded, AppColors.primary),
    'revision': (Icons.replay_rounded, Color(0xFF3B82F6)),
    'break': (Icons.coffee_rounded, AppColors.success),
    'recovery': (Icons.healing_rounded, AppColors.warning),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = <String, List<PlanBlock>>{};
    for (final b in blocks) {
      days.putIfAbsent(b.dayLabel, () => []).add(b);
    }
    final done = blocks.where((b) => b.isCompleted).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      children: [
        GradientCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.text.titleLarge?.copyWith(color: Colors.white)),
              if (subtitle != null) Text(subtitle!, style: const TextStyle(color: Colors.white70)),
              if (onToggle != null) ...[
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: blocks.isEmpty ? 0 : done / blocks.length,
                    minHeight: 8,
                    color: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.25),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$done of ${blocks.length} blocks done',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ],
            ],
          ),
        ),
        for (final entry in days.entries) ...[
          SectionHeader(entry.key),
          for (final b in entry.value)
            _TimelineBlock(
              block: b,
              icon: (_typeStyle[b.type] ?? _typeStyle['study']!).$1,
              color: (_typeStyle[b.type] ?? _typeStyle['study']!).$2,
              subjectName: b.subjectName.isNotEmpty
                  ? b.subjectName
                  : (ref.watch(subjectByIdProvider(b.subjectId))?.name ?? ''),
              onToggle: onToggle,
            ),
        ],
        const SizedBox(height: 16),
        footer,
      ],
    );
  }
}


/// One plan block drawn as a timeline: dot + line on the left, glass card on the right.
class _TimelineBlock extends StatelessWidget {
  const _TimelineBlock({
    required this.block,
    required this.icon,
    required this.color,
    required this.subjectName,
    this.onToggle,
  });

  final PlanBlock block;
  final IconData icon;
  final Color color;
  final String subjectName;
  final void Function(PlanBlock)? onToggle;

  @override
  Widget build(BuildContext context) {
    final done = block.isCompleted;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                const SizedBox(height: 22),
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? AppColors.success : color,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 8)],
                  ),
                ),
                Expanded(child: Container(width: 2, color: color.withValues(alpha: 0.25))),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                onTap: onToggle == null ? null : () => onToggle!(block),
                child: Row(
                  children: [
                    IconBadge(icon, color: color, size: 40),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            block.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              decoration: done ? TextDecoration.lineThrough : null,
                              color: done ? context.muted : null,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            [
                              block.timeRange,
                              formatMinutes(block.minutes),
                              if (subjectName.isNotEmpty) subjectName,
                            ].join(' • '),
                            style: context.text.bodySmall?.copyWith(color: context.muted),
                          ),
                        ],
                      ),
                    ),
                    if (onToggle != null)
                      Checkbox(
                        value: done,
                        shape: const CircleBorder(),
                        onChanged: (_) => onToggle!(block),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Outlined pill; the selected one is filled and gets a small green tick,
/// like "Revision" in the reference design.
class _CheckChip extends StatelessWidget {
  const _CheckChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = context.colors.onSurface;
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
            decoration: BoxDecoration(
              color: selected ? fg.withValues(alpha: 0.18) : Colors.transparent,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: fg.withValues(alpha: selected ? 0.30 : 0.22)),
            ),
            child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ),
          if (selected)
            Positioned(
              right: -4,
              top: -6,
              child: Container(
                width: 20,
                height: 20,
                decoration: const BoxDecoration(color: AppColors.success, shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded, size: 14, color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}
