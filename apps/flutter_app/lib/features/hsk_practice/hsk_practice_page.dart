import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/state_panel.dart';
import '../auth/auth_session.dart';
import 'hsk_exam_models.dart';
import 'hsk_exam_repository.dart';
import 'hsk_result_repository.dart';

class HskPracticePage extends ConsumerStatefulWidget {
  const HskPracticePage({super.key});

  @override
  ConsumerState<HskPracticePage> createState() => _HskPracticePageState();
}

class _HskPracticePageState extends ConsumerState<HskPracticePage> {
  int _level = 1;
  HskSkill _skill = HskSkill.reading;

  List<HskExamSet>? _exams;
  Object? _examsError;

  List<HskExamResult>? _history;
  Object? _historyError;

  HskExamSet? _activeExam;
  HskExamResult? _selectedHistory;
  HskExamSet? _selectedHistoryExam;
  int _questionIndex = 0;
  final Map<String, String> _readingAnswers = {};
  final Map<String, List<int>> _writingTokenIndices = {};
  bool _submitted = false;
  bool _savingResult = false;
  Object? _saveError;
  int _lastScore = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadOverview);
  }

  Future<void> _loadOverview() async {
    await Future.wait([_loadExams(), _loadHistory()]);
  }

  Future<void> _loadExams() async {
    setState(() {
      _exams = null;
      _examsError = null;
    });
    try {
      final list = await ref
          .read(hskExamRepositoryProvider)
          .listExams(level: _level, skill: _skill);
      if (mounted) setState(() => _exams = list);
    } catch (error) {
      if (mounted) setState(() => _examsError = error);
    }
  }

  Future<void> _loadHistory() async {
    setState(() => _historyError = null);
    try {
      final uid = ref.read(authSessionProvider).identity!.uid;
      final results = await ref
          .read(hskResultRepositoryProvider)
          .listResults(uid);
      if (mounted) setState(() => _history = results);
    } catch (error) {
      if (mounted) setState(() => _historyError = error);
    }
  }

  void _selectLevel(int level) {
    if (_level == level) return;
    setState(() => _level = level);
    _loadExams();
  }

  void _selectSkill(HskSkill skill) {
    if (_skill == skill) return;
    setState(() => _skill = skill);
    _loadExams();
  }

  void _startExam(HskExamSet exam) {
    setState(() {
      _selectedHistory = null;
      _selectedHistoryExam = null;
      _activeExam = exam;
      _questionIndex = 0;
      _readingAnswers.clear();
      _writingTokenIndices.clear();
      _submitted = false;
      _savingResult = false;
      _saveError = null;
      _lastScore = 0;
    });
  }

  void _exitExam() {
    setState(() {
      _activeExam = null;
      _submitted = false;
      _saveError = null;
    });
  }

  Future<void> _openHistoryDetail(HskExamResult result) async {
    final exam = await ref
        .read(hskExamRepositoryProvider)
        .findById(result.examId);
    if (!mounted) return;
    setState(() {
      _selectedHistory = result;
      _selectedHistoryExam = exam;
    });
  }

  void _closeHistoryDetail() {
    setState(() {
      _selectedHistory = null;
      _selectedHistoryExam = null;
    });
  }

  Map<String, String> _buildAnswersMap(HskExamSet exam) {
    if (exam.skill == HskSkill.reading) {
      return {
        for (final q in exam.readingQuestions)
          q.id: _readingAnswers[q.id] ?? '',
      };
    }
    return {
      for (final q in exam.writingQuestions)
        q.id: (_writingTokenIndices[q.id] ?? const <int>[])
            .map((i) => q.tokens[i])
            .join(''),
    };
  }

  int _computeScore(HskExamSet exam) {
    if (exam.skill == HskSkill.reading) {
      var correct = 0;
      for (final q in exam.readingQuestions) {
        if (_readingAnswers[q.id] == q.correctOption) correct++;
      }
      return correct;
    }
    var correct = 0;
    for (final q in exam.writingQuestions) {
      final selectedIndices = _writingTokenIndices[q.id] ?? const <int>[];
      final sentence = selectedIndices.map((i) => q.tokens[i]).join('');
      if (sentence == q.correctSentence) correct++;
    }
    return correct;
  }

  Future<void> _submitExam() async {
    final exam = _activeExam;
    if (exam == null || _savingResult) return;
    final score = _computeScore(exam);
    setState(() {
      _submitted = true;
      _lastScore = score;
      _savingResult = true;
      _saveError = null;
    });
    await _persistResult(exam, score);
  }

  Future<void> _persistResult(HskExamSet exam, int score) async {
    try {
      final uid = ref.read(authSessionProvider).identity!.uid;
      await ref
          .read(hskResultRepositoryProvider)
          .saveResult(
            uid,
            examId: exam.id,
            examTitle: exam.title,
            level: exam.level,
            skill: exam.skill,
            score: score,
            totalQuestions: exam.totalQuestions,
            completedAt: DateTime.now(),
            answers: _buildAnswersMap(exam),
          );
      if (mounted) {
        setState(() {
          _savingResult = false;
          _saveError = null;
        });
        await _loadHistory();
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _savingResult = false;
          _saveError = error;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeExam = _activeExam;
    if (activeExam != null) {
      return _submitted
          ? _buildExamResult(context, activeExam)
          : _buildExamRunner(context, activeExam);
    }
    final selectedHistory = _selectedHistory;
    if (selectedHistory != null) {
      return _buildHistoryDetail(
        context,
        selectedHistory,
        _selectedHistoryExam,
      );
    }
    return _buildOverview(context);
  }

  Widget _buildOverview(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final exams = _exams;
    final history = _history;

    return RefreshIndicator(
      onRefresh: _loadOverview,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Luyện đề HSK',
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Chọn cấp độ HSK 1–6 và kỹ năng Đọc hoặc Viết để bắt đầu làm bài.',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chọn cấp độ',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (var level = 1; level <= 6; level++)
                            ChoiceChip(
                              label: Text('HSK $level'),
                              selected: _level == level,
                              onSelected: (_) => _selectLevel(level),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Chọn phần thi',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          ChoiceChip(
                            avatar: const Icon(
                              Icons.menu_book_outlined,
                              size: 18,
                            ),
                            label: const Text('Phần Đọc (A, B, C)'),
                            selected: _skill == HskSkill.reading,
                            onSelected: (_) => _selectSkill(HskSkill.reading),
                          ),
                          ChoiceChip(
                            avatar: const Icon(
                              Icons.edit_note_outlined,
                              size: 18,
                            ),
                            label: const Text('Phần Viết (Kéo thả)'),
                            selected: _skill == HskSkill.writing,
                            onSelected: (_) => _selectSkill(HskSkill.writing),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Danh sách đề HSK $_level · ${_skill.label}',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              if (_examsError != null)
                StatePanel(
                  state: ViewState.error,
                  title: 'Không thể tải danh sách đề',
                  message: 'Vui lòng thử lại.',
                  onRetry: _loadExams,
                )
              else if (exams == null)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Row(
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(width: 16),
                        Text('Đang tải đề HSK...'),
                      ],
                    ),
                  ),
                )
              else if (exams.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Chưa có đề cho HSK $_level (${_skill.label}).',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              else
                for (final exam in exams)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                exam.skill == HskSkill.reading
                                    ? Icons.menu_book_outlined
                                    : Icons.edit_note_outlined,
                                color: colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    exam.title,
                                    style: textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${exam.totalQuestions} câu · ${exam.durationMinutes} phút',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            FilledButton(
                              onPressed: exam.totalQuestions == 0
                                  ? null
                                  : () => _startExam(exam),
                              child: const Text('Làm đề'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              const SizedBox(height: 24),
              Text(
                'Lịch sử làm đề HSK',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              if (_historyError != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text('Không thể tải lịch sử từ Firestore.'),
                        ),
                        TextButton(
                          onPressed: _loadHistory,
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (history == null)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Đang tải lịch sử làm đề...'),
                  ),
                )
              else if (history.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Chưa có lịch sử làm đề HSK.',
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                  ),
                )
              else
                Card(
                  child: Column(
                    children: [
                      for (var i = 0; i < history.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        ListTile(
                          onTap: () => _openHistoryDetail(history[i]),
                          leading: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'HSK ${history[i].level}',
                              style: TextStyle(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          title: Text(
                            history[i].examTitle,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${history[i].skill.label} · ${_formatDate(history[i].createdAt)}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${history[i].score}/${history[i].totalQuestions}',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExamRunner(BuildContext context, HskExamSet exam) {
    final total = exam.totalQuestions;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text(
                  exam.title,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextButton.icon(
                  onPressed: _exitExam,
                  icon: const Icon(Icons.close),
                  label: const Text('Thoát'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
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
                    'Câu ${_questionIndex + 1}/$total',
                    style: textTheme.labelLarge?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(999)),
              child: LinearProgressIndicator(
                minHeight: 8,
                value: (_questionIndex + 1) / total,
              ),
            ),
            const SizedBox(height: 18),
            if (exam.skill == HskSkill.reading)
              _buildReadingQuestion(
                context,
                exam.readingQuestions[_questionIndex],
              )
            else
              _buildWritingQuestion(
                context,
                exam.writingQuestions[_questionIndex],
              ),
            const SizedBox(height: 20),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _questionIndex == 0
                      ? null
                      : () => setState(() => _questionIndex--),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Trước'),
                ),
                const Spacer(),
                if (_questionIndex < total - 1)
                  FilledButton.icon(
                    onPressed: () => setState(() => _questionIndex++),
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Câu tiếp theo'),
                  )
                else
                  FilledButton.icon(
                    onPressed: _savingResult ? null : _submitExam,
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Nộp bài'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReadingQuestion(
    BuildContext context,
    HskReadingQuestion question,
  ) {
    final selected = _readingAnswers[question.id];
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (question.passage != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      question.passage!,
                      style: textTheme.bodyLarge?.copyWith(height: 1.5),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                Text(
                  question.prompt,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        for (final key in const ['A', 'B', 'C'])
          if (question.options.containsKey(key))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                color: selected == key
                    ? colorScheme.secondaryContainer
                    : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: selected == key
                        ? colorScheme.primary
                        : colorScheme.outlineVariant,
                    width: selected == key ? 1.6 : 1,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() {
                    _readingAnswers[question.id] = key;
                  }),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: selected == key
                                ? colorScheme.primary
                                : colorScheme.surfaceContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            key,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: selected == key
                                  ? Colors.white
                                  : colorScheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            question.options[key]!,
                            style: textTheme.bodyLarge,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildWritingQuestion(
    BuildContext context,
    HskWritingQuestion question,
  ) {
    final placedIndices = List<int>.from(
      _writingTokenIndices[question.id] ?? const <int>[],
    );
    final remainingIndices = [
      for (var i = 0; i < question.tokens.length; i++)
        if (!placedIndices.contains(i)) i,
    ];
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    void appendToken(int tokenIndex) {
      if (placedIndices.contains(tokenIndex)) return;
      setState(() {
        _writingTokenIndices[question.id] = [...placedIndices, tokenIndex];
      });
    }

    void removePlacedAt(int placedPos) {
      final updated = [...placedIndices]..removeAt(placedPos);
      setState(() {
        _writingTokenIndices[question.id] = updated;
      });
    }

    void movePlaced(int fromPos, int toPos) {
      if (fromPos == toPos) return;
      final updated = [...placedIndices];
      final item = updated.removeAt(fromPos);
      updated.insert(toPos, item);
      setState(() {
        _writingTokenIndices[question.id] = updated;
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question.prompt,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Kéo thả các thẻ từ vào khung bên dưới (hoặc chạm để thêm/gỡ) để sắp xếp câu đúng.',
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        DragTarget<_WritingDragData>(
          onAcceptWithDetails: (details) {
            final data = details.data;
            if (data.fromBank) {
              appendToken(data.tokenIndex);
            }
          },
          builder: (context, candidateData, rejectedData) {
            final isHovering = candidateData.isNotEmpty;
            return Card(
              color: isHovering
                  ? colorScheme.primaryContainer.withValues(alpha: 0.45)
                  : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: isHovering
                      ? colorScheme.primary
                      : colorScheme.outlineVariant,
                  width: isHovering ? 2 : 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Câu trả lời của bạn',
                          style: textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colorScheme.primary,
                          ),
                        ),
                        const Spacer(),
                        if (placedIndices.isNotEmpty)
                          TextButton(
                            onPressed: () => setState(() {
                              _writingTokenIndices[question.id] = const [];
                            }),
                            child: const Text('Xóa hết'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 64),
                      child: placedIndices.isEmpty
                          ? Center(
                              child: Text(
                                'Kéo thả hoặc chạm vào từ bên dưới để xếp câu...',
                                style: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            )
                          : Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (
                                  var pos = 0;
                                  pos < placedIndices.length;
                                  pos++
                                )
                                  DragTarget<_WritingDragData>(
                                    onAcceptWithDetails: (details) {
                                      final data = details.data;
                                      if (data.fromBank) {
                                        final updated = [...placedIndices]
                                          ..insert(pos, data.tokenIndex);
                                        setState(() {
                                          _writingTokenIndices[question.id] =
                                              updated;
                                        });
                                      } else if (data.placedPos != null) {
                                        movePlaced(data.placedPos!, pos);
                                      }
                                    },
                                    builder: (context, hovered, _) {
                                      final tokenIdx = placedIndices[pos];
                                      final label = question.tokens[tokenIdx];
                                      final chip = InputChip(
                                        label: Text(
                                          label,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 16,
                                          ),
                                        ),
                                        backgroundColor: hovered.isNotEmpty
                                            ? colorScheme.primaryContainer
                                            : colorScheme.secondaryContainer,
                                        onPressed: () => removePlacedAt(pos),
                                        onDeleted: () => removePlacedAt(pos),
                                      );
                                      return Draggable<_WritingDragData>(
                                        data: _WritingDragData(
                                          tokenIndex: tokenIdx,
                                          fromBank: false,
                                          placedPos: pos,
                                        ),
                                        feedback: Material(
                                          color: Colors.transparent,
                                          child: Chip(
                                            label: Text(
                                              label,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ),
                                        ),
                                        childWhenDragging: Opacity(
                                          opacity: 0.35,
                                          child: chip,
                                        ),
                                        child: chip,
                                      );
                                    },
                                  ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ngân hàng từ',
                  style: textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                if (remainingIndices.isEmpty)
                  Text(
                    'Đã chọn toàn bộ các từ.',
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  )
                else
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final idx in remainingIndices)
                        Draggable<_WritingDragData>(
                          data: _WritingDragData(
                            tokenIndex: idx,
                            fromBank: true,
                          ),
                          feedback: Material(
                            color: Colors.transparent,
                            child: Chip(
                              backgroundColor: colorScheme.primaryContainer,
                              label: Text(
                                question.tokens[idx],
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                          childWhenDragging: Opacity(
                            opacity: 0.35,
                            child: ActionChip(
                              label: Text(question.tokens[idx]),
                              onPressed: () {},
                            ),
                          ),
                          child: ActionChip(
                            label: Text(
                              question.tokens[idx],
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                            onPressed: () => appendToken(idx),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildExamResult(BuildContext context, HskExamSet exam) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final total = exam.totalQuestions;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              color: colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.emoji_events_outlined,
                      size: 48,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Hoàn thành ${exam.title}',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Điểm: $_lastScore/$total',
                      style: textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_savingResult)
                      const Text('Đang lưu kết quả lên Firestore...')
                    else if (_saveError != null)
                      Column(
                        children: [
                          Text(
                            'Chưa thể lưu kết quả lên Firestore.',
                            style: TextStyle(color: colorScheme.error),
                          ),
                          TextButton(
                            onPressed: () => _persistResult(exam, _lastScore),
                            child: const Text('Thử lưu lại'),
                          ),
                        ],
                      )
                    else
                      const Chip(
                        avatar: Icon(Icons.cloud_done_outlined, size: 18),
                        label: Text('Đã lưu điểm vào Firestore'),
                      ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: [
                        FilledButton.icon(
                          onPressed: () => _startExam(exam),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Làm lại đề này'),
                        ),
                        OutlinedButton(
                          onPressed: _exitExam,
                          child: const Text('Quay lại danh sách'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Chi tiết đáp án',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            if (exam.skill == HskSkill.reading)
              for (var i = 0; i < exam.readingQuestions.length; i++) ...[
                _ReadingReviewCard(
                  index: i + 1,
                  question: exam.readingQuestions[i],
                  selected: _readingAnswers[exam.readingQuestions[i].id],
                ),
                const SizedBox(height: 10),
              ]
            else
              for (var i = 0; i < exam.writingQuestions.length; i++) ...[
                _WritingReviewCard(
                  index: i + 1,
                  question: exam.writingQuestions[i],
                  userSentence:
                      (_writingTokenIndices[exam.writingQuestions[i].id] ??
                              const <int>[])
                          .map((idx) => exam.writingQuestions[i].tokens[idx])
                          .join(''),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryDetail(
    BuildContext context,
    HskExamResult result,
    HskExamSet? exam,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _closeHistoryDetail,
                icon: const Icon(Icons.arrow_back),
                label: const Text('Quay lại lịch sử'),
              ),
            ),
            const SizedBox(height: 8),
            Card(
              color: colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'HSK ${result.level} · ${result.skill.label}',
                            style: textTheme.labelLarge?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${result.score}/${result.totalQuestions}',
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      result.examTitle,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Thời gian nộp: ${_formatDate(result.createdAt)}',
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSecondaryContainer,
                      ),
                    ),
                    if (exam != null) ...[
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: () => _startExam(exam),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Làm lại đề này'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Chi tiết bài làm',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            if (exam == null)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('Không tìm thấy bộ đề tương ứng trong hệ thống.'),
                ),
              )
            else if (result.answers.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'Lần làm đề này chỉ lưu điểm tổng (chưa lưu chi tiết từng câu).',
                  ),
                ),
              )
            else if (exam.skill == HskSkill.reading)
              for (var i = 0; i < exam.readingQuestions.length; i++) ...[
                _ReadingReviewCard(
                  index: i + 1,
                  question: exam.readingQuestions[i],
                  selected: result.answers[exam.readingQuestions[i].id],
                ),
                const SizedBox(height: 10),
              ]
            else
              for (var i = 0; i < exam.writingQuestions.length; i++) ...[
                _WritingReviewCard(
                  index: i + 1,
                  question: exam.writingQuestions[i],
                  userSentence:
                      result.answers[exam.writingQuestions[i].id] ?? '',
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}

class _WritingDragData {
  const _WritingDragData({
    required this.tokenIndex,
    required this.fromBank,
    this.placedPos,
  });

  final int tokenIndex;
  final bool fromBank;
  final int? placedPos;
}

class _ReadingReviewCard extends StatelessWidget {
  const _ReadingReviewCard({
    required this.index,
    required this.question,
    required this.selected,
  });

  final int index;
  final HskReadingQuestion question;
  final String? selected;

  @override
  Widget build(BuildContext context) {
    final correct = selected == question.correctOption;
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  correct ? Icons.check_circle_outline : Icons.cancel_outlined,
                  color: correct ? const Color(0xFF0F766E) : colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Câu $index: ${question.prompt}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Bạn chọn: ${selected != null && selected!.isNotEmpty ? '$selected. ${question.options[selected] ?? selected}' : 'Chưa chọn'}',
            ),
            Text(
              'Đáp án đúng: ${question.correctOption}. ${question.options[question.correctOption]}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (question.explanation != null) ...[
              const SizedBox(height: 4),
              Text(
                'Giải thích: ${question.explanation}',
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WritingReviewCard extends StatelessWidget {
  const _WritingReviewCard({
    required this.index,
    required this.question,
    required this.userSentence,
  });

  final int index;
  final HskWritingQuestion question;
  final String userSentence;

  @override
  Widget build(BuildContext context) {
    final correct = userSentence == question.correctSentence;
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  correct ? Icons.check_circle_outline : Icons.cancel_outlined,
                  color: correct ? const Color(0xFF0F766E) : colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Câu $index: ${question.prompt}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Câu của bạn: ${userSentence.isEmpty ? 'Chưa xếp' : userSentence}',
            ),
            Text(
              'Đáp án đúng: ${question.correctSentence}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (question.explanation != null) ...[
              const SizedBox(height: 4),
              Text(
                'Giải thích: ${question.explanation}',
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _formatDate(DateTime value) {
  final local = value.toLocal();
  String two(int number) => number.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} '
      '${two(local.hour)}:${two(local.minute)}';
}
