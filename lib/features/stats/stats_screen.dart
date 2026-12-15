import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/study_logic.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../focus/focus_data.dart';
import '../profile/profile_data.dart';
import '../subjects/subjects_data.dart';
import '../tasks/tasks_data.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(sessionsProvider);
    return Scaffold(
      appBar: heroAppBar(context, title: 'Your progress', subtitle: 'Small steps every day add up'),
      body: AsyncView(
        value: sessions,
        onRetry: () => ref.invalidate(sessionsProvider),
        builder: (list) => RefreshIndicator(
          onRefresh: () => ref.refresh(sessionsProvider.future),
          child: _StatsBody(sessions: list),
        ),
      ),
    );
  }
}

class _StatsBody extends ConsumerWidget {
  const _StatsBody({required this.sessions});
  final List<StudySession> sessions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final week = lastSevenDaysMinutes(sessions.map((s) => (at: s.endedAt, minutes: s.minutes)));
    final weekTotal = week.fold(0, (a, b) => a + b);
    final weeklyGoal = (ref.watch(profileProvider).value?.weeklyGoalHours ?? 14) * 60;
    final streak = ref.watch(streakProvider);
    final tasks = ref.watch(tasksProvider).value ?? const <Task>[];
    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    final tasksDone = tasks.where((t) => t.completedAt != null && t.completedAt!.isAfter(weekAgo)).length;
    final totalAll = sessions.fold(0, (a, s) => a + s.minutes);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        _WeekHero(minutes: weekTotal, goal: weeklyGoal),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.6,
          children: [
            _StatTile(Icons.local_fire_department_rounded, 'Day streak', '$streak', AppColors.warning),
            _StatTile(Icons.task_alt_rounded, 'Tasks done (7d)', '$tasksDone', AppColors.success),
            _StatTile(Icons.speed_rounded, 'Daily average', formatMinutes((weekTotal / 7).round()), AppColors.teal),
            _StatTile(Icons.timer_outlined, 'Total (90d)', formatMinutes(totalAll), AppColors.pink),
          ],
        ),
        const SectionHeader('Last 7 days'),
        GlassCard(
          padding: const EdgeInsets.fromLTRB(10, 24, 16, 12),
          child: SizedBox(height: 210, child: _WeekChart(week)),
        ),
        const SectionHeader('By subject (30 days)'),
        _SubjectBreakdown(sessions: sessions),
      ],
    );
  }
}

/// Gradient card: this week's study time against the weekly goal.
class _WeekHero extends StatelessWidget {
  const _WeekHero({required this.minutes, required this.goal});
  final int minutes;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final progress = goal == 0 ? 0.0 : (minutes / goal).clamp(0.0, 1.0);
    return GradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.insights_rounded, color: Colors.white),
              const SizedBox(width: 8),
              const Expanded(child: Text('This week', style: TextStyle(color: Colors.white70))),
              Text(
                'Goal ${formatMinutes(goal)}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(formatMinutes(minutes), style: context.text.displaySmall?.copyWith(color: Colors.white)),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              color: Colors.white,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            progress >= 1 ? 'Weekly goal reached! 🎉' : '${(progress * 100).round()}% of your weekly goal',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile(this.icon, this.label, this.value, this.color);
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IconBadge(icon, color: color, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(child: Text(value, style: context.text.titleLarge)),
                Text(
                  label,
                  maxLines: 2,
                  style: context.text.bodySmall?.copyWith(color: context.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekChart extends StatelessWidget {
  const _WeekChart(this.minutes);
  final List<int> minutes;

  @override
  Widget build(BuildContext context) {
    final maxY = ((minutes.reduce((a, b) => a > b ? a : b) / 30).ceil() * 30).clamp(60, 1440).toDouble();
    final today = DateTime.now();
    final primary = context.colors.primary;

    return BarChart(
      BarChartData(
        maxY: maxY,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: maxY / 4,
          getDrawingHorizontalLine: (_) => FlLine(
            color: context.colors.onSurface.withValues(alpha: 0.08),
            strokeWidth: 1,
            dashArray: [4, 4],
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => AppColors.primary,
            getTooltipItem: (_, _, rod, _) => BarTooltipItem(
              formatMinutes(rod.toY.round()),
              const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              interval: maxY / 4,
              getTitlesWidget: (v, _) => Text(
                v == 0 ? '' : '${(v / 60).toStringAsFixed(v % 60 == 0 ? 0 : 1)}h',
                style: TextStyle(fontSize: 11, color: context.muted),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, _) {
                final day = today.subtract(Duration(days: 6 - v.toInt()));
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    v.toInt() == 6 ? 'Today' : DateFormat.E().format(day),
                    style: TextStyle(
                      fontSize: 11,
                      color: v.toInt() == 6 ? primary : context.muted,
                      fontWeight: v.toInt() == 6 ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < 7; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: minutes[i].toDouble(),
                  width: 22,
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: i == 6
                        ? const [AppColors.primary, AppColors.pink]
                        : [AppColors.primary.withValues(alpha: 0.45), AppColors.teal.withValues(alpha: 0.55)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: maxY,
                    color: primary.withValues(alpha: 0.07),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _SubjectBreakdown extends ConsumerWidget {
  const _SubjectBreakdown({required this.sessions});
  final List<StudySession> sessions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final since = DateTime.now().subtract(const Duration(days: 30));
    final bySubject = <String?, int>{};
    for (final s in sessions.where((s) => s.endedAt.isAfter(since))) {
      bySubject[s.subjectId] = (bySubject[s.subjectId] ?? 0) + s.minutes;
    }
    if (bySubject.isEmpty) {
      return const GlassCard(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: EmptyState(
          icon: Icons.donut_large_rounded,
          title: 'No study time yet',
          message: 'Start a focus session to see where your time goes.',
        ),
      );
    }

    final total = bySubject.values.fold(0, (a, b) => a + b);
    final entries = bySubject.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final rows = [
      for (final e in entries)
        (
          name: ref.watch(subjectByIdProvider(e.key))?.name ?? 'General',
          color: ref.watch(subjectByIdProvider(e.key))?.color ?? AppColors.primary,
          minutes: e.value,
        ),
    ];

    return GlassCard(
      child: Column(
        children: [
          SizedBox(
            height: 160,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sectionsSpace: 3,
                    centerSpaceRadius: 52,
                    sections: [
                      for (final r in rows)
                        PieChartSectionData(value: r.minutes.toDouble(), color: r.color, radius: 22, showTitle: false),
                    ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(formatMinutes(total), style: context.text.titleMedium),
                    Text('30 days', style: context.text.labelSmall?.copyWith(color: context.muted)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (final r in rows.take(6))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(radius: 5, backgroundColor: r.color),
                      const SizedBox(width: 8),
                      Expanded(child: Text(r.name, overflow: TextOverflow.ellipsis)),
                      Text(formatMinutes(r.minutes), style: TextStyle(color: context.muted, fontSize: 12)),
                      const SizedBox(width: 8),
                      Text(
                        '${(r.minutes * 100 / total).round()}%',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  GlowBar(value: r.minutes / total, color: r.color, height: 6),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
