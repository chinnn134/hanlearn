import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/confirm_action.dart';
import '../auth/auth_session.dart';
import 'dictionary_repository.dart';
import 'saved_word_repository.dart';

class SavedWordsPage extends ConsumerStatefulWidget {
  const SavedWordsPage({super.key});

  @override
  ConsumerState<SavedWordsPage> createState() => _SavedWordsPageState();
}

class _SavedWordsPageState extends ConsumerState<SavedWordsPage> {
  List<DictionaryDetail>? _items;
  Object? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _items = null;
      _error = null;
    });
    try {
      final uid = ref.read(authSessionProvider).identity!.uid;
      final saved = await ref.read(savedWordRepositoryProvider).list(uid);
      final details = await Future.wait(
        saved.map(
          (word) => ref.read(dictionaryRepositoryProvider).detail(word.vocabId),
        ),
      );
      if (mounted) setState(() => _items = details);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  Future<void> _remove(DictionaryDetail detail) async {
    final confirmed = await confirmAction(
      context,
      title: 'Bỏ lưu ${detail.item.hanzi}?',
      message: 'Từ sẽ bị xóa khỏi danh sách đã lưu. Lịch ôn và kết quả Quiz đã ghi vẫn được giữ.',
      confirmLabel: 'Bỏ lưu',
    );
    if (!confirmed || !mounted) return;
    try {
      final uid = ref.read(authSessionProvider).identity!.uid;
      await ref
          .read(savedWordRepositoryProvider)
          .remove(uid, detail.item.vocabId);
      await _load();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Từ đã lưu')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 40,
                              color: colorScheme.error,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Không thể tải từ đã lưu: $_error',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            FilledButton.tonal(
                              onPressed: _load,
                              child: const Text('Thử lại'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : _items == null
              ? const Center(child: CircularProgressIndicator())
              : _items!.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.bookmark_border,
                              size: 42,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Bạn chưa lưu từ nào.',
                              style: textTheme.titleMedium,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: _items!.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          '${_items!.length} từ đã lưu',
                          style: textTheme.titleMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }
                    final detail = _items![index - 1];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              detail.item.hanzi,
                              style: textTheme.titleMedium?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          title: Text(
                            '${detail.item.hanzi}  ${detail.item.pinyin}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(detail.item.meaningVi),
                          trailing: IconButton(
                            tooltip: 'Bỏ lưu ${detail.item.hanzi}',
                            onPressed: () => _remove(detail),
                            icon: const Icon(Icons.bookmark_remove_outlined),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
