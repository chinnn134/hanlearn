import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/state_panel.dart';
import '../auth/auth_session.dart';
import '../dictionary/dictionary_repository.dart';
import '../dictionary/saved_word_repository.dart';
import 'quiz_engine.dart';
import 'learning_repository.dart';

class QuizPage extends ConsumerStatefulWidget {
  const QuizPage({super.key});

  @override
  ConsumerState<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends ConsumerState<QuizPage> {
  static const _engine = QuizEngine();

  List<QuizQuestion>? _questions;
  final Map<String, String> _answers = {};
  Object? _error;
  String? _selected;
  var _index = 0;
  var _submitted = false;
  var _finished = false;
  var _saving = false;
  Object? _saveError;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _questions = null;
      _answers.clear();
      _error = null;
      _selected = null;
      _index = 0;
      _submitted = false;
      _finished = false;
      _saving = false;
      _saveError = null;
    });
    try {
      final uid = ref.read(authSessionProvider).identity!.uid;
      final saved = await ref.read(savedWordRepositoryProvider).list(uid);
      final details = await Future.wait(
        saved.map(
          (word) => ref.read(dictionaryRepositoryProvider).detail(word.vocabId),
        ),
      );
      if (mounted) {
        setState(() => _questions = _engine.createQuestions(details));
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  void _submit({required bool skip}) {
    final question = _questions![_index];
    if (!skip && _selected == null) return;
    setState(() {
      if (!skip) _answers[question.id] = _selected!;
      _submitted = true;
    });
  }

  Future<void> _next() async {
    final questions = _questions!;
    if (_index < questions.length - 1) {
      setState(() {
        _index++;
        _selected = null;
        _submitted = false;
      });
      return;
    }
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final uid = ref.read(authSessionProvider).identity!.uid;
      await ref
          .read(learningRepositoryProvider)
          .recordQuizResult(uid, questions, _answers, DateTime.now());
      if (mounted) setState(() => _finished = true);
    } catch (error) {
      if (mounted) setState(() => _saveError = error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final questions = _questions;
    return Scaffold(
      appBar: AppBar(title: const Text('Quiz')),
      body: _error != null
          ? StatePanel(
              state: ViewState.error,
              title: 'Không thể tải Quiz',
              message: 'Kiểm tra kết nối rồi thử lại.',
              onRetry: _load,
            )
          : questions == null
          ? const StatePanel(
              state: ViewState.loading,
              title: 'Đang chuẩn bị Quiz',
              message: 'Đang tạo câu hỏi từ các từ bạn đã lưu.',
            )
          : questions.isEmpty
          ? const StatePanel(
              state: ViewState.empty,
              title: 'Chưa đủ từ để tạo Quiz',
              message:
                  'Hãy lưu ít nhất hai từ có nghĩa khác nhau trong Từ điển.',
            )
          : _finished
          ? _buildResult(context, questions)
          : _buildQuestion(context, questions),
    );
  }

  Widget _buildQuestion(BuildContext context, List<QuizQuestion> questions) {
    final question = questions[_index];
    final selectedIsCorrect = _selected == question.correctAnswer;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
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
                      'Câu ${_index + 1}/${questions.length}',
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
                  value: (_index + 1) / questions.length,
                ),
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 28,
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Chọn nghĩa đúng của từ',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        question.prompt,
                        style: textTheme.displayMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.primary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              RadioGroup<String>(
                groupValue: _selected,
                onChanged: _submitted
                    ? (_) {}
                    : (value) => setState(() => _selected = value),
                child: Column(
                  children: [
                    for (final option in question.options)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          color: _submitted && option == question.correctAnswer
                              ? colorScheme.primaryContainer
                              : _submitted &&
                                    option == _selected &&
                                    !selectedIsCorrect
                              ? colorScheme.errorContainer
                              : _selected == option
                              ? colorScheme.secondaryContainer
                              : Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: _selected == option
                                  ? colorScheme.primary
                                  : colorScheme.outlineVariant,
                              width: _selected == option ? 1.5 : 1,
                            ),
                          ),
                          child: RadioListTile<String>(
                            value: option,
                            enabled: !_submitted,
                            title: Text(
                              option,
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (_submitted) ...[
                const SizedBox(height: 8),
                Card(
                  color: _selected == null
                      ? colorScheme.surfaceContainerHighest
                      : selectedIsCorrect
                      ? colorScheme.primaryContainer
                      : colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _selected == null
                                  ? Icons.skip_next_outlined
                                  : selectedIsCorrect
                                  ? Icons.check_circle_outline
                                  : Icons.cancel_outlined,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _selected == null
                                    ? 'Bạn đã bỏ qua câu này.'
                                    : selectedIsCorrect
                                    ? 'Chính xác!'
                                    : 'Chưa chính xác.',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('Đáp án: ${question.correctAnswer}'),
                        const SizedBox(height: 4),
                        Text('Giải thích: ${question.explanation}'),
                      ],
                    ),
                  ),
                ),
              ],
              if (_saveError != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Không thể lưu kết quả và lịch ôn. Vui lòng thử lại.',
                  style: TextStyle(color: colorScheme.error),
                ),
              ],
              const SizedBox(height: 16),
              if (_submitted)
                FilledButton.icon(
                  onPressed: _saving ? null : _next,
                  icon: _saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.arrow_forward),
                  label: Text(
                    _saving
                        ? 'Đang lưu'
                        : _index == questions.length - 1
                        ? 'Xem kết quả'
                        : 'Câu tiếp theo',
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _submit(skip: true),
                        child: const Text('Bỏ qua'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _selected == null
                            ? null
                            : () => _submit(skip: false),
                        child: const Text('Kiểm tra'),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResult(BuildContext context, List<QuizQuestion> questions) {
    final score = _engine.score(questions, _answers);
    return StatePanelWithAction(
      title: 'Hoàn thành Quiz',
      message:
          'Đúng ${score.correct}/${score.total} · Đã trả lời ${score.answered} · Bỏ qua ${score.skipped}',
      onPressed: _load,
      actionLabel: 'Làm lại',
    );
  }
}

class StatePanelWithAction extends StatelessWidget {
  const StatePanelWithAction({
    super.key,
    required this.title,
    required this.message,
    required this.onPressed,
    required this.actionLabel,
  });

  final String title;
  final String message;
  final VoidCallback onPressed;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.emoji_events_outlined,
                      size: 36,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: onPressed,
                    icon: const Icon(Icons.refresh),
                    label: Text(actionLabel),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
