import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_session.dart';
import '../dictionary/saved_word_repository.dart';
import '../learning/learning_repository.dart';
import '../learning/review_scheduler.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  _DashboardData? _data;
  Object? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _data = null;
      _error = null;
    });
    try {
      final uid = ref.read(authSessionProvider).identity!.uid;
      final savedFuture = ref
          .read(savedWordRepositoryProvider)
          .listSnapshot(uid);
      final schedulesFuture = ref
          .read(learningRepositoryProvider)
          .listSchedulesSnapshot(uid);
      final quizFuture = ref
          .read(learningRepositoryProvider)
          .listQuizResultsSnapshot(uid, limit: 5);
      final savedSnapshot = await savedFuture;
      final scheduleSnapshot = await schedulesFuture;
      final quizSnapshot = await quizFuture;
      final saved = savedSnapshot.items;
      final schedules = scheduleSnapshot.items;
      final quizzes = quizSnapshot.items;
      final savedIds = saved.map((word) => word.vocabId).toSet();
      final scheduleById = {
        for (final schedule in schedules) schedule.vocabId: schedule,
      };
      const scheduler = ReviewScheduler();
      final now = DateTime.now();
      final learned = savedIds.where((id) {
        final schedule = scheduleById[id];
        return schedule != null && schedule.reviewCount > 0;
      }).length;
      final due = savedIds.where((id) {
        final schedule = scheduleById[id];
        return schedule == null || scheduler.isDue(schedule, now);
      }).length;
      final recentReviews =
          schedules
              .where((schedule) => schedule.lastReviewedAt != null)
              .toList(growable: false)
            ..sort((a, b) => b.lastReviewedAt!.compareTo(a.lastReviewedAt!));
      if (mounted) {
        setState(() {
          _data = _DashboardData(
            savedCount: saved.length,
            learnedCount: learned,
            dueCount: due,
            quizzes: quizzes,
            recentReviews: recentReviews.take(5).toList(growable: false),
            isFromCache:
                savedSnapshot.isFromCache ||
                scheduleSnapshot.isFromCache ||
                quizSnapshot.isFromCache,
            mayBeCapped:
                savedSnapshot.mayHaveMore || scheduleSnapshot.mayHaveMore,
          );
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return RefreshIndicator(
      onRefresh: _load,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 900
              ? 3
              : constraints.maxWidth >= 560
              ? 2
              : 1;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [colorScheme.primary, const Color(0xFF173558)],
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Chào mừng đến HanLearn AI',
                                style: textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Theo dõi tiến độ và tiếp tục phiên học gần nhất.',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.88),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (constraints.maxWidth >= 480) ...[
                          const SizedBox(width: 16),
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              '汉',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _HomeAction(
                        label: 'Tra từ',
                        icon: Icons.search,
                        path: '/dictionary',
                        tint: Color(0xFF2563EB),
                      ),
                      _HomeAction(
                        label: 'Từ đã lưu',
                        icon: Icons.bookmark_outline,
                        path: '/saved-words',
                        tint: Color(0xFF0F766E),
                      ),
                      _HomeAction(
                        label: 'Ôn Flashcard',
                        icon: Icons.style_outlined,
                        path: '/flashcards',
                        tint: Color(0xFF7C3AED),
                      ),
                      _HomeAction(
                        label: 'Làm Quiz',
                        icon: Icons.quiz_outlined,
                        path: '/quiz',
                        tint: Color(0xFFD97706),
                      ),
                      _HomeAction(
                        label: 'Ôn hôm nay',
                        icon: Icons.today_outlined,
                        path: '/progress',
                        tint: Color(0xFFC84B31),
                      ),
                      _HomeAction(
                        label: 'Luyện đề HSK',
                        icon: Icons.assignment_outlined,
                        path: '/hsk-practice',
                        tint: Color(0xFF4F46E5),
                      ),
                      _HomeAction(
                        label: 'Scanner',
                        icon: Icons.document_scanner_outlined,
                        path: '/scanner',
                        tint: Color(0xFF0284C7),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  if (_error != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Không thể tải Dashboard',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text('Kiểm tra kết nối rồi thử lại.'),
                            const SizedBox(height: 12),
                            FilledButton.tonal(
                              onPressed: _load,
                              child: const Text('Thử lại'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (data == null)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Row(
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(width: 16),
                            Expanded(child: Text('Đang tải Dashboard...')),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    Row(
                      children: [
                        Chip(
                          avatar: Icon(
                            data.isFromCache
                                ? Icons.cloud_off_outlined
                                : Icons.cloud_done_outlined,
                            size: 18,
                            color: data.isFromCache
                                ? colorScheme.onSurfaceVariant
                                : const Color(0xFF0F766E),
                          ),
                          label: Text(
                            data.isFromCache
                                ? 'Dữ liệu lưu cục bộ'
                                : 'Đã đồng bộ từ máy chủ',
                          ),
                        ),
                      ],
                    ),
                    if (data.isFromCache) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Bạn đang xem dữ liệu cache. Kéo xuống để thử đồng bộ lại khi có mạng.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (data.mayBeCapped) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Dashboard đang hiển thị tối đa 100 từ/lịch ôn gần nhất.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: columns,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: columns == 1 ? 2.6 : 2.1,
                      children: [
                        _MetricCard(
                          label: 'Từ đã lưu',
                          value: data.savedCount,
                          icon: Icons.bookmark_outline,
                          tint: const Color(0xFF0F766E),
                        ),
                        _MetricCard(
                          label: 'Từ đã học',
                          value: data.learnedCount,
                          icon: Icons.school_outlined,
                          tint: const Color(0xFF2563EB),
                        ),
                        _MetricCard(
                          label: 'Đến hạn hôm nay',
                          value: data.dueCount,
                          icon: Icons.today_outlined,
                          tint: const Color(0xFFC84B31),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    _SectionTitle(
                      title: 'Quiz gần đây',
                      empty: data.quizzes.isEmpty,
                      emptyMessage: 'Chưa có kết quả Quiz.',
                    ),
                    if (data.quizzes.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Card(
                        child: Column(
                          children: [
                            for (var i = 0; i < data.quizzes.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                leading: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFD97706)
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.quiz_outlined,
                                    color: Color(0xFFD97706),
                                  ),
                                ),
                                title: Text(
                                  '${data.quizzes[i].score}/${data.quizzes[i].totalQuestions} câu đúng',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '${data.quizzes[i].answeredQuestions} đã trả lời · '
                                  '${data.quizzes[i].skippedQuestions} bỏ qua · '
                                  '${_formatDate(data.quizzes[i].createdAt)}',
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    _SectionTitle(
                      title: 'Lịch sử học',
                      empty: data.recentReviews.isEmpty,
                      emptyMessage: 'Chưa có lượt ôn Flashcard hoặc Quiz.',
                    ),
                    if (data.recentReviews.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Card(
                        child: Column(
                          children: [
                            for (
                              var i = 0;
                              i < data.recentReviews.length;
                              i++
                            ) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                leading: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: colorScheme.primaryContainer,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    Icons.history,
                                    color: colorScheme.primary,
                                  ),
                                ),
                                title: Text(
                                  'Đã ôn ${data.recentReviews[i].reviewCount} lượt',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  'Mã từ ${data.recentReviews[i].vocabId} · '
                                  '${_formatDate(data.recentReviews[i].lastReviewedAt!)}',
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 18,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Lịch sử quét chưa được lưu; ảnh OCR chỉ được xử lý trong request hiện tại.',
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DashboardData {
  const _DashboardData({
    required this.savedCount,
    required this.learnedCount,
    required this.dueCount,
    required this.quizzes,
    required this.recentReviews,
    required this.isFromCache,
    required this.mayBeCapped,
  });

  final int savedCount;
  final int learnedCount;
  final int dueCount;
  final List<QuizResult> quizzes;
  final List<ReviewSchedule> recentReviews;
  final bool isFromCache;
  final bool mayBeCapped;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.tint,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: tint, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.empty,
    required this.emptyMessage,
  });

  final String title;
  final bool empty;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
      if (empty) ...[
        const SizedBox(height: 8),
        Text(
          emptyMessage,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ],
  );
}

class _HomeAction extends StatelessWidget {
  const _HomeAction({
    required this.label,
    required this.icon,
    required this.path,
    required this.tint,
  });

  final String label;
  final IconData icon;
  final String path;
  final Color tint;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(
      minWidth: 156,
      maxWidth: 180,
      minHeight: 132,
    ),
    child: Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.go(path),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: tint.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(icon, color: tint),
                  ),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 14,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                label,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

String _formatDate(DateTime value) {
  final local = value.toLocal();
  String two(int number) => number.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} '
      '${two(local.hour)}:${two(local.minute)}';
}
