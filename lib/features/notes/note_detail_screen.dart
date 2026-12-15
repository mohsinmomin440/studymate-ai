import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/ai_service.dart';
import '../../core/supabase.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../flashcards/flashcards_data.dart';
import 'notes_data.dart';

class NoteDetailScreen extends ConsumerWidget {
  const NoteDetailScreen({super.key, required this.noteId});
  final String noteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final note = ref.watch(noteProvider(noteId));
    return AsyncView(
      value: note,
      onRetry: () => ref.invalidate(noteProvider(noteId)),
      builder: (note) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: Text(note.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              if (note.type == NoteType.note)
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => context.push('/note/${note.id}/edit'),
                ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () async {
                  if (!await confirmDelete(context, 'note') || !context.mounted) return;
                  final ok = await runAction(
                    context,
                    () => ref.read(notesProvider.notifier).remove(note),
                    success: 'Note deleted',
                  );
                  if (ok && context.mounted) context.pop();
                },
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(60),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: GlassCard(
                  radius: 18,
                  padding: const EdgeInsets.all(4),
                  child: TabBar(
                    dividerColor: Colors.transparent,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(
                      gradient: AppColors.gradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    labelColor: Colors.white,
                    unselectedLabelColor: context.muted,
                    labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                    tabs: const [
                      Tab(height: 38, child: _TabLabel(Icons.auto_awesome_rounded, 'Summary')),
                      Tab(height: 38, child: _TabLabel(Icons.forum_rounded, 'Ask AI')),
                      Tab(height: 38, child: _TabLabel(Icons.article_rounded, 'Content')),
                    ],
                  ),
                ),
              ),
            ),
          ),
          body: TabBarView(
            children: [
              _SummaryTab(note: note),
              _AskTab(note: note),
              _ContentTab(note: note),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryTab extends ConsumerStatefulWidget {
  const _SummaryTab({required this.note});
  final Note note;

  @override
  ConsumerState<_SummaryTab> createState() => _SummaryTabState();
}

class _SummaryTabState extends ConsumerState<_SummaryTab> {
  bool _summarizing = false;
  bool _makingCards = false;

  /// Summary just returned by the AI. The server saves it in the background,
  /// so it is shown from here instead of re-reading the table straight away.
  NoteSummary? _fresh;

  Future<void> _summarize() async {
    setState(() => _summarizing = true);
    await runAction(context, () async {
      final result = await AiService.summarize(widget.note.id);
      if (mounted) setState(() => _fresh = result);
    });
    if (mounted) setState(() => _summarizing = false);
  }

  Future<void> _makeFlashcards() async {
    setState(() => _makingCards = true);
    Deck? deck;
    await runAction(context, () async {
      final cards = await AiService.flashcards(
        topic: widget.note.title,
        sourceText: widget.note.content,
      );
      deck = await ref.read(decksProvider.notifier).create(
            title: widget.note.title,
            subjectId: widget.note.subjectId,
            cards: cards,
          );
    }, success: 'Flashcards ready!');
    if (!mounted) return;
    setState(() => _makingCards = false);
    if (deck != null) unawaited(context.push('/deck/${deck!.id}'));
  }

  @override
  Widget build(BuildContext context) {
    final summary = ref.watch(summaryProvider(widget.note.id));
    final flashcardButton = OutlinedButton.icon(
      onPressed: _makingCards ? null : _makeFlashcards,
      icon: _makingCards
          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.style_outlined),
      label: Text(_makingCards ? 'Creating flashcards…' : 'Make flashcards with AI'),
    );

    return AsyncView<NoteSummary?>(
      value: summary,
      onRetry: () => ref.invalidate(summaryProvider(widget.note.id)),
      builder: (saved) {
        final s = _fresh ?? saved;
        if (s == null || _summarizing) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const SizedBox(height: 24),
              EmptyState(
                icon: Icons.auto_awesome_rounded,
                title: _summarizing ? 'Reading your note…' : 'Get an AI summary',
                message: _summarizing
                    ? 'This usually takes 10–20 seconds.'
                    : 'AI will write a short summary and exam-ready key points. '
                        'It also prepares the note for "Ask AI".',
              ),
              if (_summarizing)
                const Center(child: CircularProgressIndicator())
              else
                FilledButton.icon(
                  onPressed: _summarize,
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: const Text('Summarise with AI'),
                ),
              const SizedBox(height: 12),
              flashcardButton,
            ],
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GradientCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
                      SizedBox(width: 8),
                      Text('AI Summary', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.summary,
                    style: context.text.bodyLarge?.copyWith(color: Colors.white, height: 1.5),
                  ),
                ],
              ),
            ),
            if (s.keyPoints.isNotEmpty) ...[
              const SectionHeader('Key points'),
              GlassCard(
                child: Padding(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final (i, point) in s.keyPoints.indexed)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 26,
                                height: 26,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(gradient: AppColors.gradient, shape: BoxShape.circle),
                                child: Text(
                                  '${i + 1}',
                                  style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w800),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Text(point, style: const TextStyle(height: 1.45))),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            flashcardButton,
            TextButton.icon(
              onPressed: _summarize,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Summarise again'),
            ),
          ],
        );
      },
    );
  }
}

class _ChatMessage {
  const _ChatMessage(this.text, {required this.fromUser, this.grounded = true});
  final String text;
  final bool fromUser;
  final bool grounded;
}

class _AskTab extends StatefulWidget {
  const _AskTab({required this.note});
  final Note note;

  @override
  State<_AskTab> createState() => _AskTabState();
}

class _AskTabState extends State<_AskTab> with AutomaticKeepAliveClientMixin {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <_ChatMessage>[];
  bool _thinking = false;

  static const _suggestions = [
    'Explain this in simple words',
    'What are the most important points?',
    'Give me 3 likely exam questions',
  ];

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final question = text.trim();
    if (question.isEmpty || _thinking) return;
    _input.clear();
    setState(() {
      _messages.add(_ChatMessage(question, fromUser: true));
      _thinking = true;
    });
    _scrollDown();
    try {
      final res = await AiService.ask(widget.note.id, question);
      _messages.add(_ChatMessage(res.answer, fromUser: false, grounded: res.grounded));
    } catch (e) {
      _messages.add(_ChatMessage('⚠️ ${friendlyError(e)}', fromUser: false));
    }
    if (!mounted) return;
    setState(() => _thinking = false);
    _scrollDown();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        Expanded(
          child: _messages.isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const EmptyState(
                      icon: Icons.forum_rounded,
                      title: 'Ask about this note',
                      message: 'Answers come only from your note, so you can trust them for exams.',
                    ),
                    for (final s in _suggestions)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ActionChip(
                          avatar: const Icon(Icons.lightbulb_outline_rounded, size: 18),
                          label: Text(s),
                          onPressed: () => _send(s),
                        ),
                      ),
                  ],
                )
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length + (_thinking ? 1 : 0),
                  itemBuilder: (_, i) {
                    if (i == _messages.length) return const _Bubble(text: '…', fromUser: false, typing: true);
                    final m = _messages[i];
                    return _Bubble(text: m.text, fromUser: m.fromUser, grounded: m.grounded);
                  },
                ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: GlassCard(
              radius: 28,
              padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Ask a question…',
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        prefixIcon: Icon(Icons.auto_awesome_rounded),
                      ),
                      onSubmitted: _send,
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: _thinking ? null : () => _send(_input.text),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.gradient,
                        boxShadow: [
                          BoxShadow(color: AppColors.pink.withValues(alpha: 0.4), blurRadius: 12, offset: const Offset(0, 4)),
                        ],
                      ),
                      child: _thinking
                          ? const Padding(
                              padding: EdgeInsets.all(14),
                              child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                            )
                          : const Icon(Icons.send_rounded, color: Colors.white, size: 22),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.text, required this.fromUser, this.grounded = true, this.typing = false});
  final String text;
  final bool fromUser;
  final bool grounded;
  final bool typing;

  @override
  Widget build(BuildContext context) {
    final dark = context.theme.brightness == Brightness.dark;
    final bg = fromUser ? context.colors.primary : Glass.fill(dark);
    final fg = fromUser ? Colors.white : context.colors.onSurface;
    return Align(
      alignment: fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(fromUser ? 20 : 6),
            bottomRight: Radius.circular(fromUser ? 6 : 20),
          ),
          gradient: fromUser ? AppColors.gradient : null,
          border: fromUser ? null : Border.all(color: Glass.border(dark)),
        ),
        child: typing
            ? const SizedBox(width: 28, height: 16, child: LinearProgressIndicator())
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(text, style: TextStyle(color: fg, height: 1.45)),
                  if (!fromUser && !grounded) ...[
                    const SizedBox(height: 8),
                    const Pill('Not found in your note', color: AppColors.warning, icon: Icons.info_outline_rounded),
                  ],
                ],
              ),
      ),
    );
  }
}

class _ContentTab extends StatelessWidget {
  const _ContentTab({required this.note});
  final Note note;

  @override
  Widget build(BuildContext context) {
    final text = note.content;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (note.type == NoteType.pdf)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Pill('Text read from PDF', color: AppColors.danger, icon: Icons.picture_as_pdf_rounded),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: SelectableText(
              text.isEmpty ? 'No text.' : text,
              style: context.text.bodyLarge?.copyWith(height: 1.6),
            ),
          ),
        ),
      ],
    );
  }
}

class _TabLabel extends StatelessWidget {
  const _TabLabel(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [Icon(icon, size: 16), const SizedBox(width: 6), Text(label)],
    );
  }
}
