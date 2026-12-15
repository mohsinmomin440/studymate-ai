import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/study_logic.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import 'flashcards_data.dart';

/// Shows due cards one by one. Tap to flip, then rate how well you knew it.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key, required this.deckId});
  final String deckId;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  List<Flashcard>? _queue;
  int _index = 0;
  bool _flipped = false;
  bool _saving = false;
  int _remembered = 0;

  @override
  void initState() {
    super.initState();
    ref.read(deckCardsProvider(widget.deckId).future).then((cards) {
      if (!mounted) return;
      final due = cards.where((c) => c.isDue).toList();
      // Nothing due: practise the whole deck instead.
      setState(() => _queue = (due.isEmpty ? [...cards] : due)..shuffle());
    });
  }

  Future<void> _rate(ReviewRating rating) async {
    final card = _queue![_index];
    setState(() => _saving = true);
    final ok = await runAction(
      context,
      () => ref.read(deckCardsProvider(widget.deckId).notifier).review(card, rating),
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (!ok) return;
      if (rating != ReviewRating.again) _remembered++;
      _index++;
      _flipped = false;
    });
    if (_index >= _queue!.length) {
      ref.invalidate(decksProvider);
      ref.invalidate(deckCardsProvider(widget.deckId));
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(deckCardsProvider(widget.deckId)); // keeps the deck loaded
    final queue = _queue;
    if (queue == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_index >= queue.length) return _done(queue.length);

    final card = queue[_index];
    return Scaffold(
      appBar: AppBar(title: Text('${_index + 1} / ${queue.length}')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              GlowBar(value: _index / queue.length, color: context.colors.primary),
              const SizedBox(height: 24),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _flipped = !_flipped),
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(card.id),
                    tween: Tween(begin: 0, end: _flipped ? pi : 0),
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.easeInOutCubic,
                    builder: (_, angle, _) {
                      final showBack = angle > pi / 2;
                      return Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.001)
                          ..rotateY(angle),
                        child: Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()..rotateY(showBack ? pi : 0),
                          child: _CardFace(
                            label: showBack ? 'Answer' : 'Question',
                            text: showBack ? card.back : card.front,
                            highlight: !showBack,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 24),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: !_flipped
                    ? SizedBox(
                        key: const ValueKey('show'),
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => setState(() => _flipped = true),
                          child: const Text('Show answer'),
                        ),
                      )
                    : Row(
                        key: const ValueKey('rate'),
                        children: [
                          _RateButton('Again', Icons.replay_rounded, AppColors.danger,
                              _saving ? null : () => _rate(ReviewRating.again)),
                          const SizedBox(width: 10),
                          _RateButton('Good', Icons.thumb_up_alt_rounded, AppColors.primary,
                              _saving ? null : () => _rate(ReviewRating.good)),
                          const SizedBox(width: 10),
                          _RateButton('Easy', Icons.bolt_rounded, AppColors.success,
                              _saving ? null : () => _rate(ReviewRating.easy)),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _done(int total) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: GlassCard(
            radius: 32,
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: ProgressRing(
                    value: total == 0 ? 0 : _remembered / total,
                    size: 140,
                    stroke: 12,
                    child: const Text('🏆', style: TextStyle(fontSize: 52)),
                  ),
                ),
                const SizedBox(height: 20),
                Text('Session complete!', textAlign: TextAlign.center, style: context.text.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  total == 0 ? 'This deck has no cards yet.' : 'You remembered $_remembered of $total cards.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.muted),
                ),
                const SizedBox(height: 28),
                FilledButton(onPressed: () => context.pop(), child: const Text('Done')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardFace extends StatelessWidget {
  const _CardFace({required this.label, required this.text, required this.highlight});
  final String label;
  final String text;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: highlight ? AppColors.gradient : null,
        color: highlight ? null : Glass.fill(context.theme.brightness == Brightness.dark),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: highlight
              ? Colors.white.withValues(alpha: 0.25)
              : Glass.border(context.theme.brightness == Brightness.dark),
        ),
        boxShadow: [
          if (highlight)
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.18),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              letterSpacing: 1.5,
              fontWeight: FontWeight.w600,
              fontSize: 12,
              color: highlight ? Colors.white70 : context.muted,
            ),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: context.text.titleLarge?.copyWith(
                    color: highlight ? Colors.white : null,
                    height: 1.4,
                  ),
                ),
              ),
            ),
          ),
          Text(
            highlight ? 'Tap to flip' : '',
            style: TextStyle(color: highlight ? Colors.white60 : context.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _RateButton extends StatelessWidget {
  const _RateButton(this.label, this.icon, this.color, this.onPressed);
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: color.withValues(alpha: 0.16),
          foregroundColor: color,
          elevation: 0,
          minimumSize: const Size(64, 64),
          side: BorderSide(color: color.withValues(alpha: 0.4)),
        ),
        onPressed: onPressed,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [Icon(icon, size: 22), const SizedBox(height: 2), Text(label)],
        ),
      ),
    );
  }
}
