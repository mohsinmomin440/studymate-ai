import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/study_logic.dart';
import '../../core/supabase.dart';
import '../../models/models.dart';

/// Flashcard decks with how many cards each has and how many are due.
class DecksNotifier extends AsyncNotifier<List<Deck>> {
  @override
  Future<List<Deck>> build() async {
    final id = ref.watch(userIdProvider);
    if (id == null) return [];
    final results = await Future.wait([
      db
          .from('flashcard_decks')
          .select('id, title, subject_id')
          .eq('user_id', id)
          .isFilter('deleted_at', null)
          .order('created_at', ascending: false),
      db
          .from('flashcards')
          .select('deck_id, next_review_at')
          .eq('user_id', id)
          .isFilter('deleted_at', null),
    ]);

    final now = DateTime.now();
    final total = <String, int>{};
    final due = <String, int>{};
    for (final c in results[1]) {
      final deckId = c['deck_id'] as String;
      total[deckId] = (total[deckId] ?? 0) + 1;
      final next = c['next_review_at'] as String?;
      if (next == null || !DateTime.parse(next).isAfter(now)) {
        due[deckId] = (due[deckId] ?? 0) + 1;
      }
    }
    return results[0]
        .map(Deck.fromMap)
        .map((d) => d.withCounts(total[d.id] ?? 0, due[d.id] ?? 0))
        .toList();
  }

  /// Creates a deck and its cards in two queries.
  Future<Deck> create({
    required String title,
    required String? subjectId,
    List<({String front, String back})> cards = const [],
  }) async {
    final deckRow = await db
        .from('flashcard_decks')
        .insert({'user_id': uid, 'title': title.trim(), 'subject_id': subjectId})
        .select('id, title, subject_id')
        .single();
    final deck = Deck.fromMap(deckRow);
    if (cards.isNotEmpty) {
      await db.from('flashcards').insert([
        for (final c in cards)
          {'deck_id': deck.id, 'user_id': uid, 'front_text': c.front, 'back_text': c.back},
      ]);
    }
    ref.invalidateSelf();
    return deck;
  }

  Future<void> remove(String deckId) async {
    await db.from('flashcard_decks').delete().eq('id', deckId);
    state = AsyncData((state.value ?? []).where((d) => d.id != deckId).toList());
  }
}

final decksProvider = AsyncNotifierProvider<DecksNotifier, List<Deck>>(
  DecksNotifier.new,
);

/// Total cards due for review across all decks.
final dueCardsCountProvider = Provider<int>((ref) {
  final decks = ref.watch(decksProvider).value ?? const [];
  return decks.fold(0, (sum, d) => sum + d.dueCount);
});

/// Cards of one deck.
class DeckCardsNotifier extends AsyncNotifier<List<Flashcard>> {
  DeckCardsNotifier(this.deckId);
  final String deckId;

  @override
  Future<List<Flashcard>> build() async {
    final rows = await db
        .from('flashcards')
        .select()
        .eq('deck_id', deckId)
        .isFilter('deleted_at', null)
        .order('created_at');
    return rows.map(Flashcard.fromMap).toList();
  }

  List<Flashcard> get _current => state.value ?? [];

  Future<void> add(String front, String back) async {
    final row = await db
        .from('flashcards')
        .insert({'deck_id': deckId, 'user_id': uid, 'front_text': front.trim(), 'back_text': back.trim()})
        .select()
        .single();
    state = AsyncData([..._current, Flashcard.fromMap(row)]);
    ref.invalidate(decksProvider);
  }

  Future<void> edit(Flashcard card, String front, String back) async {
    final row = await db
        .from('flashcards')
        .update({'front_text': front.trim(), 'back_text': back.trim()})
        .eq('id', card.id)
        .select()
        .single();
    final updated = Flashcard.fromMap(row);
    state = AsyncData([for (final c in _current) c.id == card.id ? updated : c]);
  }

  Future<void> remove(String cardId) async {
    await db.from('flashcards').delete().eq('id', cardId);
    state = AsyncData(_current.where((c) => c.id != cardId).toList());
    ref.invalidate(decksProvider);
  }

  /// Saves a review: schedules the next one with SM-2 and logs the rating.
  Future<void> review(Flashcard card, ReviewRating rating) async {
    final next = scheduleSm2(
      repetitions: card.repetitions,
      intervalDays: card.intervalDays,
      easeFactor: card.easeFactor,
      rating: rating,
    );
    await Future.wait([
      db.from('flashcards').update({
        'repetitions': next.repetitions,
        'interval_days': next.intervalDays,
        'ease_factor': next.easeFactor,
        'next_review_at': next.nextReviewAt.toUtc().toIso8601String(),
      }).eq('id', card.id),
      db.from('flashcard_reviews').insert({
        'flashcard_id': card.id,
        'user_id': uid,
        'rating': rating.dbValue,
      }),
    ]);
  }
}

final deckCardsProvider =
    AsyncNotifierProvider.autoDispose.family<DeckCardsNotifier, List<Flashcard>, String>(
  DeckCardsNotifier.new,
);
