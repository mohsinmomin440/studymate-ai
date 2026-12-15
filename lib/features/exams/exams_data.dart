import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/supabase.dart';
import '../../models/models.dart';

/// Exams of the signed-in student, soonest first.
class ExamsNotifier extends AsyncNotifier<List<Exam>> {
  @override
  Future<List<Exam>> build() async {
    final id = ref.watch(userIdProvider);
    if (id == null) return [];
    final rows = await db
        .from('exams')
        .select()
        .eq('user_id', id)
        .isFilter('deleted_at', null)
        .order('exam_at');
    return rows.map(Exam.fromMap).toList();
  }

  List<Exam> get _current => state.value ?? [];

  void _set(List<Exam> exams) {
    exams.sort((a, b) => a.examAt.compareTo(b.examAt));
    state = AsyncData(exams);
  }

  Future<void> add(Exam exam) async {
    final row = await db
        .from('exams')
        .insert({...exam.toMap(), 'user_id': uid})
        .select()
        .single();
    _set([..._current, Exam.fromMap(row)]);
  }

  Future<void> edit(Exam exam) async {
    final row = await db
        .from('exams')
        .update(exam.toMap())
        .eq('id', exam.id)
        .select()
        .single();
    final updated = Exam.fromMap(row);
    _set([for (final e in _current) e.id == updated.id ? updated : e]);
  }

  Future<void> remove(String id) async {
    await db.from('exams').delete().eq('id', id);
    state = AsyncData(_current.where((e) => e.id != id).toList());
  }
}

final examsProvider = AsyncNotifierProvider<ExamsNotifier, List<Exam>>(
  ExamsNotifier.new,
);

/// Exams that have not happened yet (today included).
final upcomingExamsProvider = Provider<List<Exam>>((ref) {
  final exams = ref.watch(examsProvider).value ?? const [];
  return exams.where((e) => e.daysLeft >= 0).toList();
});
