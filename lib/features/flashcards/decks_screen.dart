import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../subjects/subject_widgets.dart';
import '../subjects/subjects_data.dart';
import 'flashcards_data.dart';

class DecksScreen extends ConsumerWidget {
  const DecksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decks = ref.watch(decksProvider);
    final all = decks.value ?? const <Deck>[];
    final due = all.fold(0, (a, d) => a + d.dueCount);
    return Scaffold(
      appBar: heroAppBar(
        context,
        title: 'Flashcards',
        subtitle: due == 0 ? 'Nothing to review right now' : '$due cards due for review',
      ),
      floatingActionButton: GradientFab(
        icon: Icons.add_rounded,
        label: 'New deck',
        onPressed: () => showAppSheet(context, const _NewDeckForm()),
      ),
      body: AsyncView(
        value: decks,
        onRetry: () => ref.invalidate(decksProvider),
        builder: (list) {
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.style_rounded,
              title: 'No flashcards yet',
              message: 'Open any note and tap "Make flashcards with AI", or create a deck yourself.',
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(decksProvider.future),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
              children: [
                SummaryStrip([
                  SummaryItem(Icons.layers_rounded, '${list.length}', 'Decks', AppColors.primary),
                  SummaryItem(
                    Icons.style_rounded,
                    '${list.fold(0, (a, d) => a + d.cardCount)}',
                    'Cards',
                    AppColors.teal,
                  ),
                  SummaryItem(Icons.alarm_rounded, '$due', 'Due now', AppColors.warning),
                ]),
                const SizedBox(height: 16),
                for (final d in list) ...[_DeckTile(d), const SizedBox(height: 12)],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DeckTile extends ConsumerWidget {
  const _DeckTile(this.deck);
  final Deck deck;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subject = ref.watch(subjectByIdProvider(deck.subjectId));
    final color = subject?.color ?? context.colors.primary;
    final learned = deck.cardCount == 0 ? 0.0 : (deck.cardCount - deck.dueCount) / deck.cardCount;
    return GlassCard(
      padding: const EdgeInsets.all(16),
      onTap: () => context.push('/deck/${deck.id}'),
      child: Row(
        children: [
          // Two stacked "cards" as the deck icon.
          SizedBox(
            width: 54,
            height: 54,
            child: Stack(
              children: [
                Positioned(
                  left: 6,
                  top: 0,
                  child: Transform.rotate(
                    angle: 0.18,
                    child: Container(
                      width: 42,
                      height: 50,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 2,
                  top: 3,
                  child: Container(
                    width: 42,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [color, Color.lerp(color, AppColors.pink, 0.4)!],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 4))],
                    ),
                    child: const Icon(Icons.style_rounded, color: Colors.white, size: 22),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(deck.title, style: context.text.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(
                  '${deck.cardCount} cards${subject != null ? ' • ${subject.name}' : ''}',
                  style: context.text.bodySmall?.copyWith(color: context.muted),
                ),
                const SizedBox(height: 10),
                GlowBar(value: learned, color: color, height: 6),
              ],
            ),
          ),
          const SizedBox(width: 12),
          deck.dueCount > 0
              ? Pill('${deck.dueCount} due', color: AppColors.warning)
              : const Pill('Done', color: AppColors.success, icon: Icons.check_rounded),
        ],
      ),
    );
  }
}

class _NewDeckForm extends ConsumerStatefulWidget {
  const _NewDeckForm();

  @override
  ConsumerState<_NewDeckForm> createState() => _NewDeckFormState();
}

class _NewDeckFormState extends ConsumerState<_NewDeckForm> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  String? _subjectId;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    Deck? deck;
    final ok = await runAction(context, () async {
      deck = await ref.read(decksProvider.notifier).create(title: _title.text, subjectId: _subjectId);
    });
    if (!ok || !mounted) return;
    final router = GoRouter.of(context);
    Navigator.pop(context); // close the sheet
    unawaited(router.push('/deck/${deck!.id}'));
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('New deck', style: context.text.titleLarge),
          const SizedBox(height: 16),
          TextFormField(
            controller: _title,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Deck name'),
            validator: (v) => (v?.trim().isEmpty ?? true) ? 'Enter a name' : null,
          ),
          const SizedBox(height: 12),
          SubjectDropdown(value: _subjectId, onChanged: (v) => setState(() => _subjectId = v)),
          const SizedBox(height: 24),
          BusyButton(label: 'Create deck', onPressed: _save),
        ],
      ),
    );
  }
}

/// Cards of one deck, with add / edit / delete and a review button.
class DeckScreen extends ConsumerWidget {
  const DeckScreen({super.key, required this.deckId});
  final String deckId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deck = (ref.watch(decksProvider).value ?? const <Deck>[])
        .where((d) => d.id == deckId)
        .firstOrNull;
    final cards = ref.watch(deckCardsProvider(deckId));
    final due = cards.value?.where((c) => c.isDue).length ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(deck?.title ?? 'Deck'),
        actions: [
          IconButton(
            tooltip: 'Delete deck',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () async {
              if (!await confirmDelete(context, 'deck') || !context.mounted) return;
              final ok = await runAction(context, () => ref.read(decksProvider.notifier).remove(deckId));
              if (ok && context.mounted) context.pop();
            },
          ),
        ],
      ),
      floatingActionButton: GradientFab(
        icon: Icons.add_rounded,
        label: 'Add card',
        onPressed: () => showAppSheet(context, _CardForm(deckId: deckId)),
      ),
      body: AsyncView(
        value: cards,
        onRetry: () => ref.invalidate(deckCardsProvider(deckId)),
        builder: (list) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            GradientCard(
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    margin: const EdgeInsets.only(right: 14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.psychology_rounded, color: Colors.white, size: 28),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          due > 0 ? '$due cards to review' : 'All caught up! 🎉',
                          style: context.text.titleLarge?.copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${list.length} cards in this deck',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                      minimumSize: const Size(96, 48),
                    ),
                    onPressed: list.isEmpty ? null : () => context.push('/deck/$deckId/review'),
                    child: Text(due > 0 ? 'Review' : 'Practice'),
                  ),
                ],
              ),
            ),
            const SectionHeader('Cards'),
            if (list.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 24),
                child: EmptyState(
                  icon: Icons.add_card_rounded,
                  title: 'No cards yet',
                  message: 'Tap + to add a question and its answer.',
                ),
              ),
            for (final card in list) ...[
              GlassCard(
                padding: const EdgeInsets.all(14),
                onTap: () => showAppSheet(context, _CardForm(deckId: deckId, card: card)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Pill('Q', color: AppColors.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(card.front, style: const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                        if (card.isDue) const Icon(Icons.alarm_rounded, size: 18, color: AppColors.warning),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Pill('A', color: AppColors.teal),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            card.back,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: context.muted),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _CardForm extends ConsumerStatefulWidget {
  const _CardForm({required this.deckId, this.card});
  final String deckId;
  final Flashcard? card;

  @override
  ConsumerState<_CardForm> createState() => _CardFormState();
}

class _CardFormState extends ConsumerState<_CardForm> {
  final _form = GlobalKey<FormState>();
  late final _front = TextEditingController(text: widget.card?.front);
  late final _back = TextEditingController(text: widget.card?.back);

  @override
  void dispose() {
    _front.dispose();
    _back.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final notifier = ref.read(deckCardsProvider(widget.deckId).notifier);
    final ok = await runAction(
      context,
      () => widget.card == null
          ? notifier.add(_front.text, _back.text)
          : notifier.edit(widget.card!, _front.text, _back.text),
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    String? required(String? v) => (v?.trim().isEmpty ?? true) ? 'Required' : null;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(widget.card == null ? 'New card' : 'Edit card', style: context.text.titleLarge),
              ),
              if (widget.card != null)
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                  onPressed: () async {
                    final ok = await runAction(
                      context,
                      () => ref.read(deckCardsProvider(widget.deckId).notifier).remove(widget.card!.id),
                    );
                    if (ok && context.mounted) Navigator.pop(context);
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _front,
            autofocus: widget.card == null,
            maxLines: 3,
            minLines: 1,
            decoration: const InputDecoration(labelText: 'Front (question)'),
            validator: required,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _back,
            maxLines: 5,
            minLines: 2,
            decoration: const InputDecoration(labelText: 'Back (answer)'),
            validator: required,
          ),
          const SizedBox(height: 24),
          BusyButton(label: 'Save card', onPressed: _save),
        ],
      ),
    );
  }
}
