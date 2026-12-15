import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/supabase.dart';
import '../../models/models.dart';

/// All subjects of the signed-in student, with create / update / delete.
class SubjectsNotifier extends AsyncNotifier<List<Subject>> {
  @override
  Future<List<Subject>> build() async {
    final id = ref.watch(userIdProvider);
    if (id == null) return [];
    final rows = await db
        .from('subjects')
        .select()
        .eq('owner_id', id)
        .eq('is_archived', false)
        .isFilter('deleted_at', null)
        .order('created_at');
    return rows.map(Subject.fromMap).toList();
  }

  List<Subject> get _current => state.value ?? [];

  Future<Subject> add(Subject subject) async {
    final row = await db
        .from('subjects')
        .insert({...subject.toMap(), 'owner_id': uid})
        .select()
        .single();
    final created = Subject.fromMap(row);
    state = AsyncData([..._current, created]);
    return created;
  }

  Future<void> edit(Subject subject) async {
    final row = await db
        .from('subjects')
        .update(subject.toMap())
        .eq('id', subject.id)
        .select()
        .single();
    final updated = Subject.fromMap(row);
    state = AsyncData([for (final s in _current) s.id == updated.id ? updated : s]);
  }

  /// Tasks, notes and exams of this subject stay, just without a subject.
  Future<void> remove(String id) async {
    await db.from('subjects').delete().eq('id', id);
    state = AsyncData(_current.where((s) => s.id != id).toList());
  }
}

final subjectsProvider = AsyncNotifierProvider<SubjectsNotifier, List<Subject>>(
  SubjectsNotifier.new,
);

/// Quick lookup of a subject by id (null if missing or deleted).
final subjectByIdProvider = Provider.family<Subject?, String?>((ref, id) {
  if (id == null) return null;
  final list = ref.watch(subjectsProvider).value ?? const [];
  for (final s in list) {
    if (s.id == id) return s;
  }
  return null;
});
