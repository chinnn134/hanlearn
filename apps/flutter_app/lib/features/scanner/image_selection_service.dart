import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

enum ImageSelectionSource { gallery, camera }

class SelectedImage {
  const SelectedImage({
    required this.bytes,
    required this.fileName,
    required this.mimeType,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final String fileName;
  final String mimeType;
  final int width;
  final int height;

  int get pixelCount => width * height;
}

class ImageSelectionException implements Exception {
  const ImageSelectionException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class ImageSelectionService {
  Future<SelectedImage?> pick(ImageSelectionSource source);
}

class ImagePickerSelectionService implements ImageSelectionService {
  ImagePickerSelectionService(this._picker);

  // Leave room for multipart framing under Vercel's default 4.5 MB limit.
  static const maxBytes = 4 * 1000 * 1000;
  static const maxPixels = 20 * 1000 * 1000;

  final ImagePicker _picker;

  @override
  Future<SelectedImage?> pick(ImageSelectionSource source) async {
    XFile? file;
    try {
      file = await _picker.pickImage(
        source: source == ImageSelectionSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 75,
        requestFullMetadata: false,
      );
    } on PlatformException catch (error) {
      if (error.code == 'camera_access_denied') {
        throw const ImageSelectionException(
          'Quyền camera bị từ chối. Hãy cấp quyền trong Cài đặt rồi thử lại.',
        );
      }
      if (error.code == 'photo_access_denied') {
        throw const ImageSelectionException(
          'Không có quyền chọn ảnh từ thư viện.',
        );
      }
      throw const ImageSelectionException(
        'Không thể mở camera hoặc thư viện ảnh.',
      );
    }
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw const ImageSelectionException('Tệp ảnh trống hoặc bị hỏng.');
    }
    if (bytes.length > maxBytes) {
      throw const ImageSelectionException(
        'Ảnh vượt quá 4 MB. Hãy chọn ảnh nhỏ hơn hoặc chuyển sang JPEG.',
      );
    }
    final mimeType = _detectMimeType(bytes);
    if (mimeType == null) {
      throw const ImageSelectionException(
        'Chỉ hỗ trợ ảnh JPEG, PNG hoặc WebP hợp lệ.',
      );
    }
    ui.Codec? codec;
    try {
      codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final width = frame.image.width;
      final height = frame.image.height;
      frame.image.dispose();
      if (width <= 0 || height <= 0) {
        throw const ImageSelectionException('Không đọc được kích thước ảnh.');
      }
      if (width * height > maxPixels) {
        throw const ImageSelectionException('Ảnh vượt quá giới hạn 20 MP.');
      }
      return SelectedImage(
        bytes: bytes,
        fileName: file.name,
        mimeType: mimeType,
        width: width,
        height: height,
      );
    } on ImageSelectionException {
      rethrow;
    } catch (_) {
      throw const ImageSelectionException(
        'Tệp ảnh bị hỏng hoặc không đọc được.',
      );
    } finally {
      codec?.dispose();
    }
  }

  String? _detectMimeType(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xff &&
        bytes[1] == 0xd8 &&
        bytes[2] == 0xff) {
      return 'image/jpeg';
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4e &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0d &&
        bytes[5] == 0x0a &&
        bytes[6] == 0x1a &&
        bytes[7] == 0x0a) {
      return 'image/png';
    }
    if (bytes.length >= 12 &&
        String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
      return 'image/webp';
    }
    return null;
  }
}

final imageSelectionServiceProvider = Provider<ImageSelectionService>(
  (ref) => ImagePickerSelectionService(ImagePicker()),
);
