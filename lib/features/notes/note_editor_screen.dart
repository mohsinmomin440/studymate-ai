import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets.dart';
import '../../models/models.dart';
import '../subjects/subject_widgets.dart';
import 'notes_data.dart';

/// Write a new note, or edit an existing text note when [noteId] is given.
class NoteEditorScreen extends ConsumerWidget {
  const NoteEditorScreen({super.key, this.noteId, this.subjectId});
  final String? noteId;
  final String? subjectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (noteId == null) return _Editor(subjectId: subjectId);
    return Scaffold(
      body: AsyncView(
        value: ref.watch(noteProvider(noteId!)),
        builder: (note) => _Editor(note: note),
      ),
    );
  }
}

class _Editor extends ConsumerStatefulWidget {
  const _Editor({this.note, this.subjectId});
  final Note? note;
  final String? subjectId;

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.note?.title);
  late final _body = TextEditingController(text: widget.note?.body);
  late String? _subjectId = widget.subjectId;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final notifier = ref.read(notesProvider.notifier);
    Note? saved;
    final ok = await runAction(context, () async {
      saved = widget.note == null
          ? await notifier.addText(title: _title.text, body: _body.text, subjectId: _subjectId)
          : await notifier.editText(widget.note!, title: _title.text, body: _body.text);
    });
    if (!ok || !mounted) return;
    if (widget.note == null) {
      context.pushReplacement('/note/${saved!.id}');
    } else {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.note == null ? 'New note' : 'Edit note'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SizedBox(width: 96, height: 40, child: BusyButton(label: 'Save', onPressed: _save)),
          ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GlassCard(
              child: Column(
                children: [
                  TextFormField(
                    controller: _title,
                    textCapitalization: TextCapitalization.sentences,
                    style: context.text.titleLarge,
                    decoration: const InputDecoration(
                      hintText: 'Title, e.g. Normalisation (1NF–3NF)',
                      prefixIcon: Icon(Icons.title_rounded),
                    ),
                    validator: (v) => (v?.trim().isEmpty ?? true) ? 'Enter a title' : null,
                  ),
                  if (widget.note == null) ...[
                    const SizedBox(height: 12),
                    SubjectDropdown(value: _subjectId, onChanged: (v) => setState(() => _subjectId = v)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            GlassCard(
              padding: const EdgeInsets.all(6),
              child: TextFormField(
                controller: _body,
                minLines: 16,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                style: context.text.bodyLarge?.copyWith(height: 1.6),
                decoration: const InputDecoration(
                  hintText: 'Type or paste your notes here…\n\nTip: longer notes give better AI summaries and flashcards.',
                  alignLabelWithHint: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
                validator: (v) => (v?.trim().length ?? 0) < 20 ? 'Write at least a few lines' : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
