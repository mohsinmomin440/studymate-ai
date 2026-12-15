import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import 'subjects_data.dart';

/// Dropdown to pick a subject (or none). Used by task, note and exam forms.
class SubjectDropdown extends ConsumerWidget {
  const SubjectDropdown({
    super.key,
    required this.value,
    required this.onChanged,
    this.allowNone = true,
  });

  final String? value;
  final ValueChanged<String?> onChanged;
  final bool allowNone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjects = ref.watch(subjectsProvider).value ?? const <Subject>[];
    final selected = subjects.any((s) => s.id == value) ? value : null;
    return DropdownButtonFormField<String?>(
      initialValue: selected,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Subject',
        prefixIcon: Icon(Icons.menu_book_outlined),
      ),
      validator: allowNone ? null : (v) => v == null ? 'Choose a subject' : null,
      items: [
        if (allowNone) const DropdownMenuItem(value: null, child: Text('No subject')),
        for (final s in subjects)
          DropdownMenuItem(
            value: s.id,
            child: Row(
              children: [
                CircleAvatar(radius: 6, backgroundColor: s.color),
                const SizedBox(width: 10),
                Flexible(child: Text(s.name, overflow: TextOverflow.ellipsis)),
              ],
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

/// Opens the create / edit subject sheet.
Future<void> showSubjectForm(BuildContext context, {Subject? subject}) {
  return showAppSheet(context, _SubjectForm(subject: subject));
}

class _SubjectForm extends ConsumerStatefulWidget {
  const _SubjectForm({this.subject});
  final Subject? subject;

  @override
  ConsumerState<_SubjectForm> createState() => _SubjectFormState();
}

class _SubjectFormState extends ConsumerState<_SubjectForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.subject?.name);
  late final _desc = TextEditingController(text: widget.subject?.description);
  late Color _color = widget.subject?.color ?? AppColors.subjectPalette.first;
  late String _icon = widget.subject?.iconName ?? 'book';

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final notifier = ref.read(subjectsProvider.notifier);
    final data = Subject(
      id: widget.subject?.id ?? '',
      name: _name.text,
      description: _desc.text,
      color: _color,
      iconName: _icon,
    );
    final ok = await runAction(
      context,
      () => widget.subject == null ? notifier.add(data) : notifier.edit(data),
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.subject == null ? 'New subject' : 'Edit subject', style: context.text.titleLarge),
          const SizedBox(height: 20),
          TextFormField(
            controller: _name,
            autofocus: widget.subject == null,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Subject name', hintText: 'e.g. DBMS'),
            validator: (v) => (v?.trim().isEmpty ?? true) ? 'Enter a name' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _desc,
            decoration: const InputDecoration(labelText: 'Description (optional)'),
          ),
          const SizedBox(height: 20),
          Text('Colour', style: context.text.labelLarge),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final c in AppColors.subjectPalette)
                GestureDetector(
                  onTap: () => setState(() => _color = c),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _color.toARGB32() == c.toARGB32() ? context.colors.onSurface : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: _color.toARGB32() == c.toARGB32()
                        ? const Icon(Icons.check_rounded, color: Colors.white, size: 20)
                        : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Icon', style: context.text.labelLarge),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final e in subjectIcons.entries)
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _icon = e.key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _icon == e.key ? _color.withValues(alpha: 0.18) : Glass.fill(context.theme.brightness == Brightness.dark),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _icon == e.key ? _color : Colors.transparent, width: 2),
                    ),
                    child: Icon(e.value, color: _icon == e.key ? _color : context.muted),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 28),
          BusyButton(label: widget.subject == null ? 'Create subject' : 'Save changes', onPressed: _save),
        ],
      ),
    );
  }
}
