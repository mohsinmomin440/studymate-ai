import 'dart:math';

/// Pure study logic with no Flutter or Supabase code, so it is easy to test
/// and to explain.

/// How well the student remembered a flashcard.
enum ReviewRating {
  again(1, 'difficult'),
  good(4, 'medium'),
  easy(5, 'easy');

  const ReviewRating(this.quality, this.dbValue);

  /// SM-2 quality score (0–5).
  final int quality;

  /// Value stored in flashcard_reviews.rating.
  final String dbValue;
}

/// Result of scheduling a flashcard with the SM-2 algorithm.
class Sm2Result {
  const Sm2Result({
    required this.repetitions,
    required this.intervalDays,
    required this.easeFactor,
    required this.nextReviewAt,
  });

  final int repetitions;
  final int intervalDays;
  final double easeFactor;
  final DateTime nextReviewAt;
}

/// SuperMemo-2: decides when a card should be shown again.
///
/// * Forgotten (quality < 3): start again tomorrow.
/// * Remembered: 1 day, then 6 days, then previous interval × ease factor.
/// * The ease factor rises for easy answers and falls for hard ones,
///   but never below 1.3.
Sm2Result scheduleSm2({
  required int repetitions,
  required int intervalDays,
  required double easeFactor,
  required ReviewRating rating,
  DateTime? now,
}) {
  final q = rating.quality;
  var reps = repetitions;
  int interval;

  if (q < 3) {
    reps = 0;
    interval = 1;
  } else {
    if (reps == 0) {
      interval = 1;
    } else if (reps == 1) {
      interval = 6;
    } else {
      interval = max(1, (intervalDays * easeFactor).round());
    }
    reps += 1;
  }

  final ease = max(1.3, easeFactor + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02)));
  final roundedEase = (ease * 100).round() / 100;

  return Sm2Result(
    repetitions: reps,
    intervalDays: interval,
    easeFactor: roundedEase,
    nextReviewAt: (now ?? DateTime.now()).add(Duration(days: interval)),
  );
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Number of days in a row (ending today, or yesterday if nothing yet today)
/// on which the student studied at least once.
int studyStreak(Iterable<DateTime> sessionTimes, {DateTime? today}) {
  final days = sessionTimes.map(dateOnly).toSet();
  var day = dateOnly(today ?? DateTime.now());
  if (!days.contains(day)) {
    day = day.subtract(const Duration(days: 1));
  }
  var streak = 0;
  while (days.contains(day)) {
    streak++;
    day = day.subtract(const Duration(days: 1));
  }
  return streak;
}

/// Minutes studied on each of the last 7 days, oldest first (index 6 = today).
List<int> lastSevenDaysMinutes(
  Iterable<({DateTime at, int minutes})> sessions, {
  DateTime? today,
}) {
  final end = dateOnly(today ?? DateTime.now());
  final result = List<int>.filled(7, 0);
  for (final s in sessions) {
    final diff = end.difference(dateOnly(s.at)).inDays;
    if (diff >= 0 && diff < 7) result[6 - diff] += s.minutes;
  }
  return result;
}

/// "2h 15m", "45m".
String formatMinutes(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '${m}m';
  if (m == 0) return '${h}h';
  return '${h}h ${m}m';
}
