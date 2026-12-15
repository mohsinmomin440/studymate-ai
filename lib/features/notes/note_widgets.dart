import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/supabase.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../subjects/subjects_data.dart';
import 'notes_data.dart';

class NoteTile extends ConsumerWidget {
  const NoteTile(this.note, {super.key, this.showSubject = false});
  final Note note;
  final bool showSubject;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subject = showSubject ? ref.watch(subjectByIdProvider(note.subjectId)) : null;
    final isPdf = note.type == NoteType.pdf;
    final color = isPdf ? AppColors.danger : (subject?.color ?? context.colors.primary);
    final preview = note.content.trim().replaceAll(RegExp(r'\s+'), ' ');
    return GlassCard(
      padding: const EdgeInsets.all(14),
      onTap: () => context.push('/note/${note.id}'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color, Color.lerp(color, AppColors.pink, 0.4)!],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(15),
              boxShadow: [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 5))],
            ),
            child: Icon(isPdf ? Icons.picture_as_pdf_rounded : Icons.description_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(note.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.titleMedium),
                if (!isPdf && preview.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    preview,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall?.copyWith(color: context.muted, height: 1.35),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (subject != null) Pill(subject.name, color: subject.color),
                    Pill(isPdf ? 'PDF' : 'Note', color: isPdf ? AppColors.danger : AppColors.teal),
                    Pill(
                      DateFormat('d MMM').format(note.updatedAt),
                      icon: Icons.schedule_rounded,
                      color: context.muted,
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

/// Lets the student choose between writing a note and uploading a PDF.
Future<void> showAddNoteSheet(BuildContext context, {required String? subjectId}) {
  return showAppSheet(context, _AddNoteSheet(subjectId: subjectId));
}

class _AddNoteSheet extends ConsumerWidget {
  const _AddNoteSheet({required this.subjectId});
  final String? subjectId;

  Future<void> _uploadPdf(BuildContext context, WidgetRef ref) async {
    final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: const ['pdf']);
    if (file == null || !context.mounted) return;
    final bytes = await file.readAsBytes();
    if (bytes.lengthInBytes > 20 * 1024 * 1024) {
      if (context.mounted) showSnack(context, 'PDF must be smaller than 20 MB', error: true);
      return;
    }
    if (!context.mounted) return;

    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context); // close the sheet
    messenger.showSnackBar(
      const SnackBar(content: Text('Uploading and reading PDF…'), duration: Duration(minutes: 1)),
    );
    try {
      final note = await ref.read(notesProvider.notifier).addPdf(
            fileName: file.name,
            bytes: bytes,
            subjectId: subjectId,
          );
      messenger.hideCurrentSnackBar();
      unawaited(router.push('/note/${note.id}'));
    } catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(friendlyError(e)), backgroundColor: AppColors.danger));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Add study material', style: context.text.titleLarge),
        const SizedBox(height: 16),
        _Option(
          icon: Icons.edit_note_rounded,
          color: context.colors.primary,
          title: 'Write a note',
          subtitle: 'Type or paste your notes',
          onTap: () {
            final router = GoRouter.of(context);
            Navigator.pop(context); // close the sheet first
            router.push(subjectId == null ? '/note/new' : '/note/new?subject=$subjectId');
          },
        ),
        const SizedBox(height: 10),
        _Option(
          icon: Icons.picture_as_pdf_rounded,
          color: AppColors.danger,
          title: 'Upload a PDF',
          subtitle: 'Text is read from the PDF for AI features',
          onTap: () => _uploadPdf(context, ref),
        ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: IconBadge(icon, color: color, size: 48),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        onTap: onTap,
      ),
    );
  }
}
