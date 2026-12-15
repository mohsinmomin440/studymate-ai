import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../../core/supabase.dart';
import '../../models/models.dart';

/// Columns needed for lists (the large text columns are left out).
const _listColumns = 'id, subject_id, title, doc_type, size_bytes, storage_path, updated_at';

/// All notes and PDFs of the signed-in student, newest first.
class NotesNotifier extends AsyncNotifier<List<Note>> {
  @override
  Future<List<Note>> build() async {
    final id = ref.watch(userIdProvider);
    if (id == null) return [];
    final rows = await db
        .from('documents')
        .select(_listColumns)
        .eq('owner_id', id)
        .inFilter('doc_type', ['note', 'pdf'])
        .isFilter('deleted_at', null)
        .order('updated_at', ascending: false);
    return rows.map(Note.fromMap).toList();
  }

  List<Note> get _current => state.value ?? [];

  Future<Note> addText({
    required String title,
    required String body,
    required String? subjectId,
  }) async {
    final row = await db
        .from('documents')
        .insert({
          'owner_id': uid,
          'subject_id': subjectId,
          'title': title.trim(),
          'doc_type': 'note',
          'body_text': body.trim(),
          'size_bytes': body.length,
        })
        .select()
        .single();
    final note = Note.fromMap(row);
    state = AsyncData([note, ..._current]);
    return note;
  }

  Future<Note> editText(Note note, {required String title, required String body}) async {
    final row = await db
        .from('documents')
        .update({'title': title.trim(), 'body_text': body.trim(), 'size_bytes': body.length})
        .eq('id', note.id)
        .select()
        .single();
    final updated = Note.fromMap(row);
    state = AsyncData([updated, ..._current.where((n) => n.id != note.id)]);
    ref.invalidate(noteProvider(note.id));
    return updated;
  }

  /// Uploads a PDF to private storage and saves its text for the AI.
  Future<Note> addPdf({
    required String fileName,
    required Uint8List bytes,
    required String? subjectId,
  }) async {
    // Reading text from a PDF is slow, so it runs on a background isolate.
    final text = await Isolate.run(() => _extractPdfText(bytes));
    if (text.trim().length < 20) {
      throw const StorageException(
        'No readable text found in this PDF (scanned images are not supported).',
      );
    }

    final path = '$uid/${DateTime.now().millisecondsSinceEpoch}_${_safeName(fileName)}';
    await db.storage.from('documents').uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'application/pdf'),
        );

    try {
      final row = await db
          .from('documents')
          .insert({
            'owner_id': uid,
            'subject_id': subjectId,
            'title': _titleFromFile(fileName),
            'doc_type': 'pdf',
            'extracted_text': text,
            'storage_path': path,
            'mime_type': 'application/pdf',
            'size_bytes': bytes.lengthInBytes,
          })
          .select()
          .single();
      final note = Note.fromMap(row);
      state = AsyncData([note, ..._current]);
      return note;
    } catch (_) {
      // Do not leave an orphan file behind if the row could not be saved.
      await db.storage.from('documents').remove([path]);
      rethrow;
    }
  }

  Future<void> remove(Note note) async {
    await db.from('documents').delete().eq('id', note.id);
    if (note.storagePath != null) {
      await db.storage.from('documents').remove([note.storagePath!]);
    }
    state = AsyncData(_current.where((n) => n.id != note.id).toList());
  }

  /// "Unit 3 Notes.pdf" → "Unit 3 Notes" (the database allows 240 characters).
  static String _titleFromFile(String fileName) {
    final title = fileName.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '').trim();
    if (title.isEmpty) return 'PDF notes';
    return title.length > 200 ? title.substring(0, 200) : title;
  }

  static String _safeName(String name) =>
      name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
}

String _extractPdfText(Uint8List bytes) {
  final doc = PdfDocument(inputBytes: bytes);
  try {
    return PdfTextExtractor(doc).extractText().trim();
  } finally {
    doc.dispose();
  }
}

final notesProvider = AsyncNotifierProvider<NotesNotifier, List<Note>>(
  NotesNotifier.new,
);

/// One note with its full text.
final noteProvider = FutureProvider.autoDispose.family<Note, String>((ref, id) async {
  final row = await db.from('documents').select().eq('id', id).single();
  return Note.fromMap(row);
});

/// Saved AI summary of a note, or null if not generated yet.
final summaryProvider = FutureProvider.autoDispose.family<NoteSummary?, String>((ref, id) async {
  final row = await db
      .from('document_summaries')
      .select('summary_text, key_points')
      .eq('document_id', id)
      .maybeSingle();
  return row == null ? null : NoteSummary.fromMap(row);
});
