import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_session.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  static const _apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final identity = session.identity;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text('Cài đặt', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 20),
            _SettingsSection(
              title: 'Tài khoản và dữ liệu',
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.email_outlined),
                  title: const Text('Email đăng nhập'),
                  subtitle: Text(identity?.email ?? 'Không có email'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.fingerprint),
                  title: const Text('UID dữ liệu'),
                  subtitle: Text(identity?.uid ?? 'Không có phiên đăng nhập'),
                ),
                const Text(
                  'Saved Words, lịch ôn và kết quả Quiz được tách riêng theo UID này.',
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SettingsSection(
              title: 'Cấu hình bản core',
              children: [
                _StatusTile(
                  icon: Icons.dns_outlined,
                  title: 'Backend từ điển',
                  status: _apiBaseUrl.isEmpty ? 'Chưa cấu hình' : 'Đã cấu hình',
                  detail: _apiBaseUrl.isEmpty
                      ? 'Truyền API_BASE_URL khi build hoặc run.'
                      : _apiBaseUrl,
                  ready: _apiBaseUrl.isNotEmpty,
                ),
                _StatusTile(
                  icon: Icons.document_scanner_outlined,
                  title: 'OCR',
                  status: _apiBaseUrl.isEmpty
                      ? 'Chưa cấu hình backend'
                      : 'Qua backend',
                  detail: 'PaddleOCR chạy ở backend khi OCR_PROVIDER=paddleocr; ảnh chỉ gửi khi bấm Nhận dạng.',
                  ready: _apiBaseUrl.isNotEmpty,
                ),
                _StatusTile(
                  icon: Icons.auto_awesome_outlined,
                  title: 'AI giải thích',
                  status: _apiBaseUrl.isEmpty
                      ? 'Chưa cấu hình backend'
                      : 'Qua backend',
                  detail: 'Gemini chỉ được gọi khi người dùng bấm tạo giải thích; API key chỉ tồn tại ở backend.',
                  ready: _apiBaseUrl.isNotEmpty,
                ),
              ],
            ),
            const SizedBox(height: 24),
            const _SettingsSection(
              title: 'Quyền riêng tư',
              children: [
                Text(
                  'Ảnh OCR chỉ được gửi tới backend khi người dùng chủ động bấm Nhận dạng và không được lưu lâu dài mặc định. Không lưu API key trong ứng dụng hoặc repository.',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const Divider(),
          ...children,
        ],
      ),
    ),
  );
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({
    required this.icon,
    required this.title,
    required this.status,
    required this.detail,
    required this.ready,
  });

  final IconData icon;
  final String title;
  final String status;
  final String detail;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: ready
                ? colorScheme.primaryContainer
                : colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            color: ready ? colorScheme.primary : colorScheme.onSurfaceVariant,
          ),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(detail),
        trailing: Semantics(
          label: '$title: $status',
          child: Chip(
            backgroundColor: ready
                ? colorScheme.primaryContainer
                : colorScheme.surfaceContainer,
            avatar: Icon(
              ready ? Icons.check_circle_outline : Icons.info_outline,
              size: 18,
              color: ready ? colorScheme.primary : colorScheme.onSurfaceVariant,
            ),
            label: Text(status),
          ),
        ),
      ),
    );
  }
}
