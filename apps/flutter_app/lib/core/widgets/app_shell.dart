import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.currentPath, required this.child});

  final String currentPath;
  final Widget child;

  static const _paths = [
    '/',
    '/dictionary',
    '/saved-words',
    '/progress',
    '/hsk-practice',
  ];
  static const _labels = ['Home', 'Tra từ', 'Từ đã lưu', 'Ôn tập', 'Luyện đề'];
  static const _icons = [
    Icons.home_outlined,
    Icons.search,
    Icons.bookmark_outline,
    Icons.bar_chart_outlined,
    Icons.assignment_outlined,
  ];

  int get _selectedIndex {
    final index = _paths.indexOf(currentPath);
    return index < 0 ? 0 : index;
  }

  String get _title => switch (currentPath) {
    '/' => 'Home',
    '/dictionary' => 'Tra từ',
    '/saved-words' => 'Từ đã lưu',
    '/flashcards' => 'Flashcard',
    '/quiz' => 'Quiz',
    '/progress' => 'Ôn hôm nay',
    '/hsk-practice' => 'Luyện đề HSK',
    '/scanner' => 'Scanner',
    '/profile' => 'Hồ sơ',
    '/settings' => 'Cài đặt',
    _ => 'HanLearn AI',
  };

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 800;
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(9),
              ),
              alignment: Alignment.center,
              child: Text(
                '汉',
                style: TextStyle(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(child: Text(_title, overflow: TextOverflow.ellipsis)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: IconButton(
              tooltip: 'Scanner',
              onPressed: () => context.go('/scanner'),
              style: IconButton.styleFrom(
                backgroundColor: currentPath == '/scanner'
                    ? colorScheme.primaryContainer
                    : colorScheme.surfaceContainer,
              ),
              icon: Icon(
                Icons.document_scanner_outlined,
                color: currentPath == '/scanner'
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              tooltip: 'Hồ sơ',
              onPressed: () => context.go('/profile'),
              style: IconButton.styleFrom(
                backgroundColor: currentPath == '/profile'
                    ? colorScheme.primaryContainer
                    : colorScheme.surfaceContainer,
              ),
              icon: Icon(
                Icons.person_outline,
                color: currentPath == '/profile'
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  labelType: NavigationRailLabelType.all,
                  leading: const SizedBox(height: 8),
                  destinations: [
                    for (var i = 0; i < _paths.length; i++)
                      NavigationRailDestination(
                        icon: Icon(_icons[i]),
                        label: Text(_labels[i]),
                      ),
                  ],
                  onDestinationSelected: (index) => context.go(_paths[index]),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: child),
              ],
            )
          : child,
      bottomNavigationBar: wide
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: colorScheme.outlineVariant),
                ),
              ),
              child: NavigationBar(
                selectedIndex: _selectedIndex,
                destinations: [
                  for (var i = 0; i < _paths.length; i++)
                    NavigationDestination(
                      icon: Icon(_icons[i]),
                      label: _labels[i],
                    ),
                ],
                onDestinationSelected: (index) => context.go(_paths[index]),
              ),
            ),
    );
  }
}
