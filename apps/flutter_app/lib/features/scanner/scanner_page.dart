import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'image_selection_service.dart';
import 'ocr_repository.dart';

class ScannerPage extends ConsumerStatefulWidget {
  const ScannerPage({super.key});

  @override
  ConsumerState<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends ConsumerState<ScannerPage> {
  final _manualText = TextEditingController();
  SelectedImage? _image;
  OcrRecognition? _recognition;
  String? _error;
  var _busy = false;

  @override
  void dispose() {
    _manualText.dispose();
    super.dispose();
  }

  void _openDictionary() {
    final text = _manualText.text.trim();
    if (text.isEmpty) return;
    context.go(
      Uri(path: '/dictionary', queryParameters: {'q': text}).toString(),
    );
  }

  Future<void> _pick(ImageSelectionSource source) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final image = await ref.read(imageSelectionServiceProvider).pick(source);
      if (image != null && mounted) {
        setState(() {
          _image = image;
          _recognition = null;
        });
      }
    } on ImageSelectionException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không thể mở bộ chọn ảnh. Hãy thử lại.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recognize() async {
    final image = _image;
    if (image == null) return;
    setState(() {
      _busy = true;
      _error = null;
      _recognition = null;
    });
    try {
      final result = await ref.read(ocrRepositoryProvider).recognize(image);
      if (!mounted) return;
      setState(() {
        _recognition = result;
        if (result.text.trim().isNotEmpty) {
          _manualText.text = result.text.trim();
        }
      });
    } on OcrApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không thể nhận dạng ảnh. Hãy thử lại.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Scanner')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Chuẩn bị ảnh chữ Hán',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Ảnh chỉ được gửi tới PaddleOCR qua backend khi bạn bấm Nhận dạng. Ảnh không được lưu lâu dài mặc định.',
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _pick(ImageSelectionSource.gallery),
                  icon: const Icon(Icons.upload_file_outlined),
                  label: Text(kIsWeb ? 'Chọn ảnh từ máy' : 'Chọn từ thư viện'),
                ),
                if (!kIsWeb)
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _pick(ImageSelectionSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Chụp bằng camera'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Định dạng: JPEG/PNG/WebP · tối đa 8 MiB và 20 MP.'),
            if (_busy) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
            ],
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (_image case final image?) ...[
              const SizedBox(height: 20),
              Semantics(
                label: 'Ảnh đã chọn để preview',
                image: true,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 420),
                    child: Image.memory(
                      image.bytes,
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${image.fileName} · ${image.width}×${image.height} · '
                '${(image.bytes.length / 1024).toStringAsFixed(1)} KiB',
              ),
              const SizedBox(height: 8),
              const Text(
                'Codec Flutter áp dụng hướng EXIF khi preview. Backend OCR chỉ nhận JPEG hoặc PNG.',
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed:
                    _busy ||
                        (image.mimeType != 'image/jpeg' &&
                            image.mimeType != 'image/png')
                    ? null
                    : _recognize,
                icon: const Icon(Icons.document_scanner_outlined),
                label: Text(_busy ? 'Đang nhận dạng…' : 'Nhận dạng chữ'),
              ),
              if (image.mimeType == 'image/webp') ...[
                const SizedBox(height: 8),
                Text(
                  'WebP chỉ dùng để preview. Hãy chọn JPEG hoặc PNG để nhận dạng.',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
            if (_recognition case final result?) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        result.text.trim().isEmpty
                            ? 'Không tìm thấy văn bản'
                            : 'Đã nhận dạng ${result.detections.length} vùng chữ',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text('Thời gian backend: ${result.processingTimeMs} ms'),
                      if (result.hasLowConfidence) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Có vùng độ tin cậy thấp. Hãy kiểm tra và sửa văn bản trước khi tra.',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Text(
              'Nhập và xác nhận văn bản',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Kiểm tra và sửa kết quả OCR, hoặc nhập/dán thủ công. Chỉ văn bản bạn xác nhận mới được chuyển sang tra từ.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _manualText,
              minLines: 2,
              maxLines: 5,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _openDictionary(),
              decoration: const InputDecoration(
                labelText: 'Văn bản cần xác nhận',
                hintText: 'Nhập hoặc dán chữ Hán cần tra, ví dụ: 学习',
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: _manualText.text.trim().isEmpty
                    ? null
                    : _openDictionary,
                icon: const Icon(Icons.manage_search_outlined),
                label: const Text('Tra văn bản đã xác nhận'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
