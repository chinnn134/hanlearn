import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../auth/auth_session.dart';
import 'image_selection_service.dart';

@immutable
class OcrDetection {
  const OcrDetection({
    required this.text,
    required this.confidence,
    required this.box,
  });

  final String text;
  final double? confidence;
  final List<List<int>> box;

  factory OcrDetection.fromJson(Map<String, dynamic> json) => OcrDetection(
    text: json['text'] as String,
    confidence: (json['confidence'] as num?)?.toDouble(),
    box: (json['box'] as List)
        .map((point) => List<int>.from(point as List))
        .toList(growable: false),
  );
}

@immutable
class OcrRecognition {
  const OcrRecognition({
    required this.text,
    required this.detections,
    required this.processingTimeMs,
    required this.providerVersion,
    required this.requestId,
  });

  final String text;
  final List<OcrDetection> detections;
  final int processingTimeMs;
  final String? providerVersion;
  final String requestId;

  bool get hasLowConfidence => detections.any(
    (item) => item.confidence != null && item.confidence! < 0.6,
  );

  factory OcrRecognition.fromJson(Map<String, dynamic> json) => OcrRecognition(
    text: json['text'] as String,
    detections: (json['detections'] as List)
        .map((item) => OcrDetection.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
    processingTimeMs: json['processing_time_ms'] as int,
    providerVersion: json['provider_version'] as String?,
    requestId: json['request_id'] as String,
  );
}

abstract class OcrRepository {
  Future<OcrRecognition> recognize(SelectedImage image);
}

class OcrApiException implements Exception {
  const OcrApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ApiOcrRepository implements OcrRepository {
  ApiOcrRepository(this._auth, this._client, this._baseUrl);

  final AuthRepository _auth;
  final http.Client _client;
  final String _baseUrl;

  Uri get _uri => Uri.parse(
    '${_baseUrl.replaceFirst(RegExp(r'/$'), '')}/api/v1/ocr/recognize',
  );

  Future<http.Response> _send(SelectedImage image, String token) async {
    final request = http.MultipartRequest('POST', _uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(
        http.MultipartFile.fromBytes(
          'image',
          image.bytes,
          filename: image.fileName,
          contentType: _mediaType(image.mimeType),
        ),
      );
    try {
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 125));
      return await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw const OcrApiException(
        'OCR xử lý quá lâu. Hãy thử ảnh nhỏ hoặc rõ hơn.',
      );
    } on http.ClientException {
      throw const OcrApiException(
        'Không thể kết nối OCR. Kiểm tra mạng rồi thử lại.',
      );
    }
  }

  @override
  Future<OcrRecognition> recognize(SelectedImage image) async {
    if (_baseUrl.isEmpty) {
      throw const OcrApiException('Backend OCR chưa được cấu hình.');
    }
    if (image.mimeType != 'image/jpeg' && image.mimeType != 'image/png') {
      throw const OcrApiException(
        'OCR chỉ nhận JPEG hoặc PNG. Hãy chọn ảnh khác.',
      );
    }
    if (image.bytes.length > 4 * 1000 * 1000) {
      throw const OcrApiException(
        'Ảnh vượt quá 4 MB. Hãy chọn ảnh nhỏ hơn hoặc chuyển sang JPEG.',
      );
    }
    var token = await _auth.getIdToken();
    var response = await _send(image, token);
    if (response.statusCode == 401) {
      token = await _auth.getIdToken(forceRefresh: true);
      response = await _send(image, token);
    }
    Map<String, dynamic> payload;
    try {
      payload = jsonDecode(response.body) as Map<String, dynamic>;
    } on Object {
      throw const OcrApiException('OCR trả về dữ liệu không hợp lệ.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = payload['detail'];
      final message = detail is Map ? detail['message'] : null;
      throw OcrApiException(
        message is String ? message : 'Không thể nhận dạng ảnh.',
      );
    }
    try {
      return OcrRecognition.fromJson(payload);
    } on Object {
      throw const OcrApiException('OCR trả về dữ liệu không hợp lệ.');
    }
  }
}

MediaType _mediaType(String value) {
  final parts = value.split('/');
  return MediaType(parts[0], parts[1]);
}

final ocrRepositoryProvider = Provider<OcrRepository>((ref) {
  const baseUrl = String.fromEnvironment('API_BASE_URL');
  final client = http.Client();
  ref.onDispose(client.close);
  return ApiOcrRepository(ref.watch(authRepositoryProvider), client, baseUrl);
});
