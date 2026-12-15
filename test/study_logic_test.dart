import 'package:flutter_test/flutter_test.dart';
import 'package:studymate_ai/core/study_logic.dart';

void main() {
  final now = DateTime(2026, 12, 14, 10);

  group('SM-2 scheduling', () {
    test('first good review → 1 day', () {
      final r = scheduleSm2(repetitions: 0, intervalDays: 1, easeFactor: 2.5, rating: ReviewRating.good, now: now);
      expect(r.repetitions, 1);
      expect(r.intervalDays, 1);
      expect(r.nextReviewAt, now.add(const Duration(days: 1)));
    });

    test('second good review → 6 days', () {
      final r = scheduleSm2(repetitions: 1, intervalDays: 1, easeFactor: 2.5, rating: ReviewRating.good, now: now);
      expect(r.repetitions, 2);
      expect(r.intervalDays, 6);
    });

    test('third review multiplies interval by ease factor', () {
      final r = scheduleSm2(repetitions: 2, intervalDays: 6, easeFactor: 2.5, rating: ReviewRating.easy, now: now);
      expect(r.intervalDays, 15);
      expect(r.easeFactor, 2.6);
    });

    test('"again" resets the card to tomorrow and lowers ease', () {
      final r = scheduleSm2(repetitions: 5, intervalDays: 40, easeFactor: 2.5, rating: ReviewRating.again, now: now);
      expect(r.repetitions, 0);
      expect(r.intervalDays, 1);
      expect(r.easeFactor, lessThan(2.5));
    });

    test('ease factor never drops below 1.3', () {
      final r = scheduleSm2(repetitions: 0, intervalDays: 1, easeFactor: 1.3, rating: ReviewRating.again, now: now);
      expect(r.easeFactor, 1.3);
    });
  });

  group('study streak', () {
    test('counts consecutive days ending today', () {
      final times = [now, now.subtract(const Duration(days: 1)), now.subtract(const Duration(days: 2))];
      expect(studyStreak(times, today: now), 3);
    });

    test('still counts if today has no session yet', () {
      final times = [now.subtract(const Duration(days: 1)), now.subtract(const Duration(days: 2))];
      expect(studyStreak(times, today: now), 2);
    });

    test('a gap breaks the streak', () {
      final times = [now, now.subtract(const Duration(days: 2))];
      expect(studyStreak(times, today: now), 1);
    });

    test('no sessions → 0', () {
      expect(studyStreak(const [], today: now), 0);
    });
  });

  test('last seven days buckets minutes by day', () {
    final result = lastSevenDaysMinutes([
      (at: now, minutes: 25),
      (at: now, minutes: 20),
      (at: now.subtract(const Duration(days: 6)), minutes: 30),
      (at: now.subtract(const Duration(days: 7)), minutes: 99),
    ], today: now);
    expect(result, [30, 0, 0, 0, 0, 0, 45]);
  });

  test('formatMinutes', () {
    expect(formatMinutes(45), '45m');
    expect(formatMinutes(120), '2h');
    expect(formatMinutes(135), '2h 15m');
  });
}
