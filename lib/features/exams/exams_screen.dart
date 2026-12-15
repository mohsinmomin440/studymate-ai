import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../subjects/subject_widgets.dart';
import '../subjects/subjects_data.dart';
import 'exams_data.dart';

class ExamsScreen extends ConsumerWidget {
  const ExamsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exams = ref.watch(examsProvider);
    final upcomingCount = (exams.value ?? const <Exam>[]).where((e) => e.daysLeft >= 0).length;
    return Scaffold(
      appBar: heroAppBar(
        context,
        title: 'Exams',
        subtitle: upcomingCount == 0 ? 'No exams coming up' : '$upcomingCount upcoming',
      ),
      floatingActionButton: GradientFab(
        icon: Icons.add_rounded,
        label: 'Add exam',
        onPressed: () => showExamForm(context),
      ),
      body: AsyncView(
        value: exams,
        onRetry: () => ref.invalidate(examsProvider),
        builder: (all) {
          if (all.isEmpty) {
            return const EmptyState(
              icon: Icons.event_note_rounded,
              title: 'No exams yet',
              message: 'Add your exam dates to see a countdown on your home screen.',
            );
          }
          final upcoming = all.where((e) => e.daysLeft >= 0).toList();
          final past = all.where((e) => e.daysLeft < 0).toList().reversed.toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
            children: [
              if (upcoming.isNotEmpty) _NextExamHero(upcoming.first),
              if (upcoming.length > 1) const SectionHeader('Upcoming'),
              for (final e in upcoming.skip(1)) ...[ExamCard(e), const SizedBox(height: 10)],
              if (past.isNotEmpty) const SectionHeader('Finished'),
              for (final e in past) ...[ExamCard(e), const SizedBox(height: 10)],
            ],
          );
        },
      ),
    );
  }
}

/// Big gradient countdown for the nearest exam.
class _NextExamHero extends ConsumerWidget {
  const _NextExamHero(this.exam);
  final Exam exam;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subject = ref.watch(subjectByIdProvider(exam.subjectId));
    final days = exam.daysLeft;
    return GestureDetector(
      onTap: () => showExamForm(context, exam: exam),
      child: GradientCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Next exam', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 4),
                  Text(exam.title, style: context.text.titleLarge?.copyWith(color: Colors.white)),
                  const SizedBox(height: 6),
                  Text(
                    [
                      subject?.name ?? exam.subjectName,
                      DateFormat('EEE, d MMM • h:mm a').format(exam.examAt),
                    ].where((s) => s.isNotEmpty).join('  •  '),
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                  if (exam.location != null) ...[
                    const SizedBox(height: 2),
                    Text('📍 ${exam.location}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    days == 0 ? 'Today' : '$days',
                    style: context.text.headlineMedium?.copyWith(color: Colors.white, fontSize: days == 0 ? 20 : 32),
                  ),
                  if (days > 0)
                    Text(days == 1 ? 'day left' : 'days left', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Exam with a big "days left" counter.
class ExamCard extends ConsumerWidget {
  const ExamCard(this.exam, {super.key});
  final Exam exam;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subject = ref.watch(subjectByIdProvider(exam.subjectId));
    final color = subject?.color ?? context.colors.primary;
    final days = exam.daysLeft;
    final urgent = days >= 0 && days <= 3;
    final accent = days < 0 ? context.muted : (urgent ? AppColors.danger : color);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showExamForm(context, exam: exam),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: days < 0
                      ? null
                      : LinearGradient(
                          colors: [accent, Color.lerp(accent, AppColors.pink, 0.4)!],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                  color: days < 0 ? accent.withValues(alpha: 0.12) : null,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: days < 0
                      ? null
                      : [BoxShadow(color: accent.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 6))],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      days < 0 ? '✓' : (days == 0 ? 'Today' : '$days'),
                      style: context.text.titleLarge?.copyWith(
                        color: days < 0 ? accent : Colors.white,
                        fontSize: days == 0 ? 16 : 22,
                      ),
                    ),
                    if (days > 0)
                      Text(days == 1 ? 'day' : 'days', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(exam.title, style: context.text.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      [
                        subject?.name ?? exam.subjectName,
                        DateFormat('EEE, d MMM • h:mm a').format(exam.examAt),
                      ].where((s) => s.isNotEmpty).join('  •  '),
                      style: context.text.bodySmall?.copyWith(color: context.muted),
                    ),
                    if (exam.location != null) ...[
                      const SizedBox(height: 2),
                      Text('📍 ${exam.location}', style: context.text.bodySmall?.copyWith(color: context.muted)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showExamForm(BuildContext context, {Exam? exam, String? subjectId}) {
  return showAppSheet(context, _ExamForm(exam: exam, subjectId: subjectId));
}

class _ExamForm extends ConsumerStatefulWidget {
  const _ExamForm({this.exam, this.subjectId});
  final Exam? exam;
  final String? subjectId;

  @override
  ConsumerState<_ExamForm> createState() => _ExamFormState();
}

class _ExamFormState extends ConsumerState<_ExamForm> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.exam?.title);
  late final _location = TextEditingController(text: widget.exam?.location);
  late String? _subjectId = widget.exam?.subjectId ?? widget.subjectId;
  late DateTime? _at = widget.exam?.examAt;

  bool get _isEdit => widget.exam != null;

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _at ?? now.add(const Duration(days: 7)),
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 730)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: _at != null ? TimeOfDay.fromDateTime(_at!) : const TimeOfDay(hour: 10, minute: 0),
    );
    if (time == null) return;
    setState(() => _at = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_at == null) {
      showSnack(context, 'Pick the exam date', error: true);
      return;
    }
    final subject = ref.read(subjectByIdProvider(_subjectId));
    final exam = Exam(
      id: widget.exam?.id ?? '',
      title: _title.text,
      subjectId: _subjectId,
      subjectName: subject?.name ?? 'General',
      examAt: _at!,
      location: _location.text,
    );
    final notifier = ref.read(examsProvider.notifier);
    final ok = await runAction(context, () => _isEdit ? notifier.edit(exam) : notifier.add(exam));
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
              Expanded(child: Text(_isEdit ? 'Edit exam' : 'New exam', style: context.text.titleLarge)),
              if (_isEdit)
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                  onPressed: () async {
                    if (!await confirmDelete(context, 'exam') || !context.mounted) return;
                    final ok = await runAction(
                      context,
                      () => ref.read(examsProvider.notifier).remove(widget.exam!.id),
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
            decoration: const InputDecoration(labelText: 'Exam name', hintText: 'e.g. DBMS Mid-sem'),
            validator: (v) => (v?.trim().isEmpty ?? true) ? 'Enter a name' : null,
          ),
          const SizedBox(height: 12),
          SubjectDropdown(value: _subjectId, onChanged: (v) => setState(() => _subjectId = v)),
          const SizedBox(height: 12),
          TextFormField(
            controller: _location,
            decoration: const InputDecoration(labelText: 'Room / location (optional)'),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.event_rounded),
              title: Text(_at == null ? 'Pick date & time' : DateFormat('EEE, d MMM y • h:mm a').format(_at!)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _pickDate,
            ),
          ),
          const SizedBox(height: 24),
          BusyButton(label: _isEdit ? 'Save changes' : 'Add exam', onPressed: _save),
        ],
      ),
    );
  }
}
