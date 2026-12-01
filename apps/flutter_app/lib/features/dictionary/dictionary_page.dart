import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/confirm_action.dart';
import 'ai_explanation_repository.dart';
import 'dictionary_repository.dart';
import 'saved_word_repository.dart';
import '../auth/auth_session.dart';

class DictionaryPage extends ConsumerStatefulWidget {
  const DictionaryPage({super.key, this.initialQuery});

  final String? initialQuery;

  @override
  ConsumerState<DictionaryPage> createState() => _DictionaryPageState();
}

class _DictionaryPageState extends ConsumerState<DictionaryPage> {
  late final TextEditingController _query;
  List<DictionaryItem>? _items;
  DictionaryDetail? _detail;
  Object? _error;
  bool _loading = false;
  bool _saved = false;
  bool _saving = false;
  AiExplanation? _aiExplanation;
  Object? _aiError;
  bool _aiLoading = false;

  String get _errorMessage => switch (_error) {
    DictionaryApiException(:final message) => message,
    _ => 'Đã xảy ra lỗi. Vui lòng thử lại.',
  };

  @override
  void initState() {
    super.initState();
    _query = TextEditingController(text: widget.initialQuery ?? '');
    if (_query.text.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _search());
    }
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _query.text.trim();
    if (query.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
      _detail = null;
      _aiExplanation = null;
      _aiError = null;
    });
    try {
      final items = await ref.read(dictionaryRepositoryProvider).search(query);
      if (mounted) setState(() => _items = items);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openDetail(DictionaryItem item) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await ref
          .read(dictionaryRepositoryProvider)
          .detail(item.vocabId);
      final uid = ref.read(authSessionProvider).identity!.uid;
      final saved = await ref
          .read(savedWordRepositoryProvider)
          .isSaved(uid, item.vocabId);
      if (mounted) {
        setState(() {
          _detail = detail;
          _saved = saved;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleSaved() async {
    final detail = _detail;
    if (detail == null || _saving) return;
    if (_saved) {
      final confirmed = await confirmAction(
        context,
        title: 'Bỏ lưu ${detail.item.hanzi}?',
        message: 'Từ sẽ bị xóa khỏi danh sách đã lưu. Lịch ôn và kết quả Quiz đã ghi vẫn được giữ.',
        confirmLabel: 'Bỏ lưu',
      );
      if (!confirmed || !mounted) return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final uid = ref.read(authSessionProvider).identity!.uid;
      final repository = ref.read(savedWordRepositoryProvider);
      if (_saved) {
        await repository.remove(uid, detail.item.vocabId);
      } else {
        await repository.save(uid, detail.item.vocabId);
      }
      if (mounted) setState(() => _saved = !_saved);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _explainWithAi() async {
    final detail = _detail;
    if (detail == null || _aiLoading) return;
    setState(() {
      _aiLoading = true;
      _aiError = null;
    });
    try {
      final explanation = await ref
          .read(aiExplanationRepositoryProvider)
          .explain(detail.item.vocabId);
      if (mounted && _detail?.item.vocabId == explanation.vocabId) {
        setState(() => _aiExplanation = explanation);
      }
    } catch (error) {
      if (mounted) setState(() => _aiError = error);
    } finally {
      if (mounted) setState(() => _aiLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Tra từ')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    controller: _query,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _search(),
                    decoration: InputDecoration(
                      labelText: 'Nhập hoặc dán Hanzi/Pinyin',
                      hintText: 'Ví dụ: 学习, xuéxí hoặc xue xi',
                      prefixIcon: const Icon(Icons.translate),
                      suffixIcon: IconButton(
                        tooltip: 'Tra từ',
                        onPressed: _loading ? null : _search,
                        icon: const Icon(Icons.search),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (_loading)
                const ClipRRect(
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                  child: LinearProgressIndicator(minHeight: 6),
                ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Card(
                  color: colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Không thể tra từ: $_errorMessage',
                          style: TextStyle(
                            color: colorScheme.onErrorContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        FilledButton.tonal(
                          onPressed: _search,
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (!_loading &&
                  _error == null &&
                  _items != null &&
                  _items!.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        children: [
                          Icon(
                            Icons.search_off_outlined,
                            size: 40,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Không tìm thấy mục từ trong corpus hiện tại.',
                            style: textTheme.titleMedium,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (_detail case final detail?)
                Column(
                  children: [
                    _DetailCard(
                      detail: detail,
                      saved: _saved,
                      saving: _saving,
                      onToggleSaved: _toggleSaved,
                    ),
                    const SizedBox(height: 14),
                    _AiExplanationCard(
                      explanation: _aiExplanation,
                      error: _aiError,
                      loading: _aiLoading,
                      onExplain: _explainWithAi,
                    ),
                  ],
                ),
              if (_detail == null)
                for (final item in _items ?? const <DictionaryItem>[])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => _openDetail(item),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  item.hanzi,
                                  style: textTheme.titleLarge?.copyWith(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${item.hanzi}  ${item.pinyin}',
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item.meaningVi,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AiExplanationCard extends StatelessWidget {
  const _AiExplanationCard({
    required this.explanation,
    required this.error,
    required this.loading,
    required this.onExplain,
  });

  final AiExplanation? explanation;
  final Object? error;
  final bool loading;
  final VoidCallback onExplain;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      color: colorScheme.secondaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Icon(Icons.auto_awesome, color: colorScheme.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'AI giải thích',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Chip(label: Text('Nội dung do AI tạo')),
            const SizedBox(height: 8),
            Text(
              'Nội dung tham khảo, không thay thế nghĩa và Pinyin đã xác minh.',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSecondaryContainer,
              ),
            ),
            if (loading) ...[
              const SizedBox(height: 14),
              const ClipRRect(
                borderRadius: BorderRadius.all(Radius.circular(999)),
                child: LinearProgressIndicator(minHeight: 6),
              ),
              const SizedBox(height: 8),
              const Text('Đang tạo giải thích…'),
            ] else if (explanation case final value?) ...[
              const Divider(),
              Text(value.explanationVi, style: textTheme.bodyLarge),
              for (final example in value.examples) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        example.zh,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        example.pinyin,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(example.vi),
                    ],
                  ),
                ),
              ],
              if (value.radicalNoteVi case final note?) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('Ghi chú bộ thủ: $note'),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                'Model: ${value.providerVersion ?? 'không xác định'}',
                style: textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ] else ...[
              if (error != null) ...[
                const Divider(),
                Text(
                  error is AiApiException
                      ? (error! as AiApiException).message
                      : 'AI tạm thời không khả dụng. Hãy thử lại sau.',
                  style: TextStyle(
                    color: colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                const Text('Thông tin từ điển phía trên vẫn được giữ nguyên.'),
              ],
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: onExplain,
                icon: const Icon(Icons.auto_awesome),
                label: Text(error == null ? 'Tạo giải thích AI' : 'Thử lại AI'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.detail,
    required this.saved,
    required this.saving,
    required this.onToggleSaved,
  });
  final DictionaryDetail detail;
  final bool saved;
  final bool saving;
  final VoidCallback onToggleSaved;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              detail.item.hanzi,
              style: textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Phồn thể: ${detail.traditional}',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${detail.item.pinyin} · ${detail.pinyinNumeric}',
                style: textTheme.titleMedium?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: saving ? null : onToggleSaved,
              icon: Icon(saved ? Icons.bookmark_remove : Icons.bookmark_add),
              label: Text(saved ? 'Bỏ lưu' : 'Lưu từ'),
            ),
            const Divider(),
            Text(
              'Nghĩa tiếng Việt',
              style: textTheme.titleSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            for (final sense in detail.meaningViSenses)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('• $sense', style: textTheme.bodyLarge),
              ),
            const SizedBox(height: 12),
            if (detail.examples.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Chưa có ví dụ đã được xác minh cho mục từ này.',
                ),
              ),
            const SizedBox(height: 14),
            Text(
              'Nguồn: OpenCidian · ${detail.license}',
              style: textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Xem ghi công đầy đủ'),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(detail.attribution),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
