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
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Scanner')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.document_scanner_outlined,
                              size: 20,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Chuẩn bị ảnh chữ Hán',
                              style: textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Ảnh chỉ được gửi tới PaddleOCR qua backend khi bạn bấm Nhận dạng. Ảnh không được lưu lâu dài mặc định.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          FilledButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _pick(ImageSelectionSource.gallery),
                            icon: const Icon(Icons.upload_file_outlined),
                            label: Text(
                              kIsWeb ? 'Chọn ảnh từ máy' : 'Chọn từ thư viện',
                            ),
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
                      const SizedBox(height: 8),
                      Text(
                        'Định dạng: JPEG/PNG/WebP · tối đa 8 MiB và 20 MP.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (_busy) ...[
                        const SizedBox(height: 16),
                        const ClipRRect(
                          borderRadius: BorderRadius.all(Radius.circular(999)),
                          child: LinearProgressIndicator(minHeight: 6),
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: colorScheme.onErrorContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      if (_image case final image?) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: colorScheme.outlineVariant,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 88,
                                height: 88,
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: colorScheme.surfaceContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Semantics(
                                  label: 'Ảnh đã chọn để preview',
                                  image: true,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.memory(
                                      image.bytes,
                                      fit: BoxFit.contain,
                                      gaplessPlayback: true,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${image.fileName} · ${image.width}×${image.height} · '
                                      '${(image.bytes.length / 1024).toStringAsFixed(1)} KiB',
                                      style: textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Codec Flutter áp dụng hướng EXIF khi preview. Backend OCR chỉ nhận JPEG hoặc PNG.',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    FilledButton.icon(
                                      onPressed:
                                          _busy ||
                                              (image.mimeType != 'image/jpeg' &&
                                                  image.mimeType != 'image/png')
                                          ? null
                                          : _recognize,
                                      icon: const Icon(
                                        Icons.document_scanner_outlined,
                                      ),
                                      label: Text(
                                        _busy
                                            ? 'Đang nhận dạng…'
                                            : 'Nhận dạng chữ',
                                      ),
                                    ),
                                    if (image.mimeType == 'image/webp') ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        'WebP chỉ dùng để preview. Hãy chọn JPEG hoặc PNG để nhận dạng.',
                                        style: TextStyle(
                                          color: colorScheme.error,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (_recognition case final result?) ...[
                const SizedBox(height: 16),
                Card(
                  color: colorScheme.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          result.text.trim().isEmpty
                              ? 'Không tìm thấy văn bản'
                              : 'Đã nhận dạng ${result.detections.length} vùng chữ',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Thời gian backend: ${result.processingTimeMs} ms',
                        ),
                        if (result.hasLowConfidence) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Có vùng độ tin cậy thấp. Hãy kiểm tra và sửa văn bản trước khi tra.',
                            style: TextStyle(
                              color: colorScheme.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nhập và xác nhận văn bản',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Kiểm tra và sửa kết quả OCR, hoặc nhập/dán thủ công. Chỉ văn bản bạn xác nhận mới được chuyển sang tra từ.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 14),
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
                      const SizedBox(height: 14),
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
            ],
          ),
        ),
      ),
    );
  }
}
