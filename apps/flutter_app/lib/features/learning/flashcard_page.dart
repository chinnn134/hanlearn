import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/state_panel.dart';
import '../auth/auth_session.dart';
import '../dictionary/dictionary_repository.dart';
import '../dictionary/saved_word_repository.dart';
import 'learning_repository.dart';
import 'review_scheduler.dart';

class FlashcardPage extends ConsumerStatefulWidget {
  const FlashcardPage({super.key, this.dueOnly = false});

  final bool dueOnly;

  @override
  ConsumerState<FlashcardPage> createState() => _FlashcardPageState();
}

class _FlashcardPageState extends ConsumerState<FlashcardPage> {
  List<DictionaryDetail>? _cards;
  final Map<String, bool> _sessionRatings = {};
  Object? _error;
  var _index = 0;
  var _showAnswer = false;
  var _saving = false;
  var _reviewingUnknownOnly = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _cards = null;
      _error = null;
      _index = 0;
      _showAnswer = false;
      _reviewingUnknownOnly = false;
      _sessionRatings.clear();
    });
    try {
      final uid = ref.read(authSessionProvider).identity!.uid;
      final saved = await ref.read(savedWordRepositoryProvider).list(uid);
      var selected = saved;
      if (widget.dueOnly) {
        final schedules = await ref
            .read(learningRepositoryProvider)
            .listSchedules(uid);
        final scheduleById = {
          for (final schedule in schedules) schedule.vocabId: schedule,
        };
        const scheduler = ReviewScheduler();
        final now = DateTime.now();
        selected = saved
            .where((word) {
              final schedule = scheduleById[word.vocabId];
              return schedule == null || scheduler.isDue(schedule, now);
            })
            .toList(growable: false);
      }
      final cards = await Future.wait(
        selected.map(
          (word) => ref.read(dictionaryRepositoryProvider).detail(word.vocabId),
        ),
      );
      if (mounted) setState(() => _cards = cards);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  void _move(int offset) {
    final cards = _cards!;
    setState(() {
      _index = (_index + offset).clamp(0, cards.length - 1);
      _showAnswer = false;
    });
  }

  void _startUnknownSession(List<DictionaryDetail> unknownCards) {
    if (unknownCards.isEmpty) return;
    setState(() {
      _cards = unknownCards;
      _index = 0;
      _showAnswer = false;
      _reviewingUnknownOnly = true;
      _sessionRatings.clear();
    });
  }

  Future<void> _rate(bool known) async {
    final cards = _cards!;
    final card = cards[_index];
    setState(() => _saving = true);
    try {
      final uid = ref.read(authSessionProvider).identity!.uid;
      await ref
          .read(learningRepositoryProvider)
          .recordFlashcardReview(
            uid,
            card.item.vocabId,
            known ? ReviewRating.good : ReviewRating.again,
            DateTime.now(),
          );
      if (!mounted) return;
      setState(() {
        _sessionRatings[card.item.vocabId] = known;
        if (_index < cards.length - 1) {
          _index++;
          _showAnswer = false;
        }
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể lưu lịch ôn. Vui lòng thử lại.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cards = _cards;
    return Scaffold(
      appBar: AppBar(title: const Text('Flashcard')),
      body: _error != null
          ? StatePanel(
              state: ViewState.error,
              title: 'Không thể tải Flashcard',
              message: 'Kiểm tra kết nối rồi thử lại.',
              onRetry: _load,
            )
          : cards == null
          ? const StatePanel(
              state: ViewState.loading,
              title: 'Đang chuẩn bị Flashcard',
              message: 'Đang tải các từ bạn đã lưu.',
            )
          : cards.isEmpty
          ? StatePanel(
              state: ViewState.empty,
              title: widget.dueOnly
                  ? 'Đã hoàn thành ôn hôm nay'
                  : 'Chưa có Flashcard',
              message: widget.dueOnly
                  ? '0 từ đến hạn. Hãy quay lại khi lịch ôn tiếp theo đến.'
                  : 'Hãy lưu ít nhất một từ trong Từ điển để bắt đầu học.',
            )
          : _buildSession(context, cards),
    );
  }

  Widget _buildSession(BuildContext context, List<DictionaryDetail> cards) {
    final detail = cards[_index];
    final completed = _sessionRatings.length == cards.length;
    final unknownCards = cards
        .where((card) => _sessionRatings[card.item.vocabId] == false)
        .toList(growable: false);
    final knownCount = _sessionRatings.values.where((known) => known).length;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Thẻ ${_index + 1}/${cards.length}',
                          style: textTheme.labelLarge?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (_reviewingUnknownOnly) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.secondary.withValues(
                              alpha: 0.12,
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Từ chưa biết',
                            style: textTheme.labelMedium?.copyWith(
                              color: colorScheme.secondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    'Đã đánh giá ${_sessionRatings.length}/${cards.length}',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: const BorderRadius.all(Radius.circular(999)),
                child: LinearProgressIndicator(
                  minHeight: 8,
                  value: _sessionRatings.length / cards.length,
                ),
              ),
              const SizedBox(height: 20),
              Semantics(
                button: true,
                label: _showAnswer ? 'Ẩn đáp án' : 'Lật thẻ xem đáp án',
                child: InkWell(
                  key: const Key('flashcard-surface'),
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => setState(() => _showAnswer = !_showAnswer),
                  child: Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                      side: BorderSide(
                        color: _showAnswer
                            ? colorScheme.primary.withValues(alpha: 0.35)
                            : colorScheme.outlineVariant,
                        width: _showAnswer ? 1.5 : 1,
                      ),
                    ),
                    child: AnimatedSize(
                      duration: const Duration(milliseconds: 180),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 28,
                        ),
                        child: _showAnswer
                            ? _Answer(detail: detail)
                            : Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colorScheme.surfaceContainer,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      'Mặt trước',
                                      style: textTheme.labelMedium?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  Text(
                                    detail.item.hanzi,
                                    style: textTheme.displayLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: colorScheme.primary,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 20),
                                  Wrap(
                                    alignment: WrapAlignment.center,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 6,
                                    children: [
                                      Icon(
                                        Icons.touch_app_outlined,
                                        size: 18,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                      Text(
                                        'Chạm vào thẻ để xem đáp án',
                                        textAlign: TextAlign.center,
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _index == 0 ? null : () => _move(-1),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Trước'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => setState(() => _showAnswer = !_showAnswer),
                    icon: const Icon(Icons.flip),
                    label: Text(_showAnswer ? 'Ẩn đáp án' : 'Lật thẻ'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _index == cards.length - 1
                        ? null
                        : () => _move(1),
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Sau'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _saving ? null : () => _rate(false),
                      icon: const Icon(Icons.replay),
                      label: const Text('Chưa biết'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _saving ? null : () => _rate(true),
                      icon: const Icon(Icons.check),
                      label: const Text('Đã biết'),
                    ),
                  ),
                ],
              ),
              if (completed) ...[
                const SizedBox(height: 20),
                Card(
                  color: colorScheme.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.celebration_outlined,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Đã đánh giá toàn bộ ${cards.length} thẻ trong lượt học này.',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Chip(
                              avatar: const Icon(
                                Icons.check_circle_outline,
                                size: 18,
                                color: Color(0xFF0F766E),
                              ),
                              label: Text('Đã biết: $knownCount'),
                            ),
                            Chip(
                              avatar: Icon(
                                Icons.replay,
                                size: 18,
                                color: colorScheme.secondary,
                              ),
                              label: Text('Chưa biết: ${unknownCards.length}'),
                            ),
                          ],
                        ),
                        if (unknownCards.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Các từ chưa biết:',
                            style: textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final card in unknownCards)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: colorScheme.outlineVariant,
                                    ),
                                  ),
                                  child: Text(
                                    '${card.item.hanzi} · ${card.item.pinyin}',
                                    style: textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            if (unknownCards.isNotEmpty)
                              FilledButton.icon(
                                onPressed: () =>
                                    _startUnknownSession(unknownCards),
                                icon: const Icon(Icons.style_outlined),
                                label: Text(
                                  'Tạo thẻ từ chưa biết (${unknownCards.length})',
                                ),
                              ),
                            OutlinedButton(
                              onPressed: _load,
                              child: const Text('Học lại'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Answer extends StatelessWidget {
  const _Answer({required this.detail});

  final DictionaryDetail detail;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          detail.item.hanzi,
          style: textTheme.displaySmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: colorScheme.primary,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          detail.item.pinyin,
          style: textTheme.headlineSmall?.copyWith(
            color: colorScheme.secondary,
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            detail.meaningViSenses.join('; '),
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Ví dụ',
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        if (detail.examples.isEmpty)
          Text(
            'Chưa có ví dụ đã được xác minh cho mục từ này.',
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          )
        else
          ...detail.examples.map(
            (example) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  [example['zh'], example['pinyin'], example['vi']]
                      .whereType<String>()
                      .where((value) => value.isNotEmpty)
                      .join('\n'),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
