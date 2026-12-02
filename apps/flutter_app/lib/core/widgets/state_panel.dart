import 'package:flutter/material.dart';

enum ViewState { loading, empty, error, notReady }

class StatePanel extends StatelessWidget {
  const StatePanel({
    super.key,
    required this.state,
    required this.title,
    required this.message,
    this.onRetry,
  });

  final ViewState state;
  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final icon = switch (state) {
      ViewState.loading => Icons.hourglass_empty,
      ViewState.empty => Icons.inbox_outlined,
      ViewState.error => Icons.error_outline,
      ViewState.notReady => Icons.construction_outlined,
    };
    final badgeBg = switch (state) {
      ViewState.error => colorScheme.errorContainer,
      ViewState.notReady => colorScheme.surfaceContainer,
      _ => colorScheme.primaryContainer,
    };
    final iconColor = switch (state) {
      ViewState.error => colorScheme.error,
      _ => colorScheme.primary,
    };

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
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    alignment: Alignment.center,
                    child: state == ViewState.loading
                        ? const SizedBox.square(
                            dimension: 28,
                            child: CircularProgressIndicator(strokeWidth: 3),
                          )
                        : Icon(icon, size: 32, color: iconColor),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: colorScheme.onSurfaceVariant),
                    textAlign: TextAlign.center,
                  ),
                  if (state == ViewState.error && onRetry != null) ...[
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Thử lại'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
