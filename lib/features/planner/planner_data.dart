import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/supabase.dart';
import '../../models/models.dart';
import '../subjects/subjects_data.dart';

/// The student's most recently saved AI study plan.
class PlanNotifier extends AsyncNotifier<StudyPlan?> {
  @override
  Future<StudyPlan?> build() async {
    final id = ref.watch(userIdProvider);
    if (id == null) return null;
    final plan = await db
        .from('study_plans')
        .select('id, title, created_at')
        .eq('user_id', id)
        .eq('is_confirmed', true)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    if (plan == null) return null;
    final items = await db
        .from('study_plan_items')
        .select()
        .eq('study_plan_id', plan['id'] as String)
        .order('order_index');
    return StudyPlan(
      id: plan['id'] as String,
      title: plan['title'] as String,
      createdAt: DateTime.parse(plan['created_at'] as String).toLocal(),
      blocks: items.map(PlanBlock.fromMap).toList(),
    );
  }

  /// Saves an AI-generated plan the student accepted. Replaces the old plan.
  Future<void> save({
    required String title,
    required bool weekly,
    required double dailyHours,
    required List<PlanBlock> blocks,
  }) async {
    final subjects = ref.read(subjectsProvider).value ?? const [];
    String? subjectIdFor(String name) {
      final n = name.trim().toLowerCase();
      for (final s in subjects) {
        if (s.name.toLowerCase() == n) return s.id;
      }
      return null;
    }

    final old = state.value;
    final plan = await db
        .from('study_plans')
        .insert({
          'user_id': uid,
          'title': title,
          'horizon': weekly ? 'weekly' : 'daily',
          'daily_hours': dailyHours,
          'is_confirmed': true,
        })
        .select('id')
        .single();
    final planId = plan['id'] as String;
    try {
      await db.from('study_plan_items').insert([
        for (final (i, b) in blocks.indexed)
          {
            'study_plan_id': planId,
            'user_id': uid,
            'subject_id': subjectIdFor(b.subjectName),
            'day_label': b.dayLabel,
            'time_range': b.timeRange,
            'title': b.title,
            'session_type': b.type,
            'duration_minutes': b.minutes,
            'order_index': i,
          },
      ]);
    } catch (_) {
      await db.from('study_plans').delete().eq('id', planId);
      rethrow;
    }
    if (old != null) {
      await db.from('study_plans').delete().eq('id', old.id);
    }
    ref.invalidateSelf();
    await future;
  }

  Future<void> toggle(PlanBlock block) async {
    final plan = state.value;
    if (plan == null || block.id == null) return;
    await db
        .from('study_plan_items')
        .update({'is_completed': !block.isCompleted})
        .eq('id', block.id!);
    state = AsyncData(StudyPlan(
      id: plan.id,
      title: plan.title,
      createdAt: plan.createdAt,
      blocks: [
        for (final b in plan.blocks)
          if (b.id == block.id)
            PlanBlock(
              id: b.id,
              subjectId: b.subjectId,
              dayLabel: b.dayLabel,
              timeRange: b.timeRange,
              title: b.title,
              subjectName: b.subjectName,
              minutes: b.minutes,
              type: b.type,
              isCompleted: !b.isCompleted,
            )
          else
            b,
      ],
    ));
  }

  Future<void> remove() async {
    final plan = state.value;
    if (plan == null) return;
    await db.from('study_plans').delete().eq('id', plan.id);
    state = const AsyncData(null);
  }
}

final planProvider = AsyncNotifierProvider<PlanNotifier, StudyPlan?>(PlanNotifier.new);
