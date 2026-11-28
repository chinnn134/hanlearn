import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../auth/auth_session.dart';

@immutable
class AiExample {
  const AiExample({required this.zh, required this.pinyin, required this.vi});

  final String zh;
  final String pinyin;
  final String vi;

  factory AiExample.fromJson(Map<String, dynamic> json) => AiExample(
    zh: json['zh'] as String,
    pinyin: json['pinyin'] as String,
    vi: json['vi'] as String,
  );
}

@immutable
class AiExplanation {
  const AiExplanation({
    required this.vocabId,
    required this.explanationVi,
    required this.examples,
    required this.radicalNoteVi,
    required this.generatedByAi,
    required this.providerVersion,
    required this.requestId,
  });

  final String vocabId;
  final String explanationVi;
  final List<AiExample> examples;
  final String? radicalNoteVi;
  final bool generatedByAi;
  final String? providerVersion;
  final String requestId;

  factory AiExplanation.fromJson(Map<String, dynamic> json) => AiExplanation(
    vocabId: json['vocabId'] as String,
    explanationVi: json['explanationVi'] as String,
    examples: (json['examples'] as List)
        .map((item) => AiExample.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
    radicalNoteVi: json['radicalNoteVi'] as String?,
    generatedByAi: json['generatedByAi'] as bool,
    providerVersion: json['providerVersion'] as String?,
    requestId: json['request_id'] as String,
  );
}

abstract class AiExplanationRepository {
  Future<AiExplanation> explain(String vocabId, {String? contextZh});
}

class AiApiException implements Exception {
  const AiApiException(this.message, {this.code, this.retryAfterSeconds});

  final String message;
  final String? code;
  final int? retryAfterSeconds;

  @override
  String toString() => message;
}

class ApiAiExplanationRepository implements AiExplanationRepository {
  ApiAiExplanationRepository(this._auth, this._client, this._baseUrl);

  final AuthRepository _auth;
  final http.Client _client;
  final String _baseUrl;

  Uri get _uri => Uri.parse(
    '${_baseUrl.replaceFirst(RegExp(r'/$'), '')}/api/v1/ai/explain',
  );

  Future<http.Response> _send(
    String vocabId,
    String? contextZh,
    String token,
  ) async {
    try {
      return await _client
          .post(
            _uri,
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'vocabId': vocabId,
              if (contextZh?.trim().isNotEmpty ?? false)
                'contextZh': contextZh!.trim(),
            }),
          )
          .timeout(const Duration(seconds: 35));
    } on TimeoutException {
      throw const AiApiException(
        'AI xử lý quá lâu. Dữ liệu từ điển vẫn có thể sử dụng.',
        code: 'SERVICE_TIMEOUT',
      );
    } on http.ClientException {
      throw const AiApiException(
        'Không thể kết nối AI. Dữ liệu từ điển vẫn có thể sử dụng.',
        code: 'NETWORK_ERROR',
      );
    }
  }

  @override
  Future<AiExplanation> explain(String vocabId, {String? contextZh}) async {
    if (_baseUrl.isEmpty) {
      throw const AiApiException(
        'Backend AI chưa được cấu hình. Dữ liệu từ điển vẫn có thể sử dụng.',
        code: 'SERVICE_NOT_CONFIGURED',
      );
    }
    var token = await _auth.getIdToken();
    var response = await _send(vocabId, contextZh, token);
    if (response.statusCode == 401) {
      token = await _auth.getIdToken(forceRefresh: true);
      response = await _send(vocabId, contextZh, token);
    }
    Map<String, dynamic> payload;
    try {
      payload = jsonDecode(response.body) as Map<String, dynamic>;
    } on Object {
      throw const AiApiException(
        'AI trả về dữ liệu không hợp lệ. Dữ liệu từ điển vẫn được giữ nguyên.',
        code: 'INVALID_RESPONSE',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = payload['detail'];
      final code = detail is Map ? detail['code'] : null;
      final retryAfter = int.tryParse(response.headers['retry-after'] ?? '');
      throw AiApiException(
        _friendlyError(code is String ? code : null),
        code: code is String ? code : null,
        retryAfterSeconds: retryAfter,
      );
    }
    try {
      final result = AiExplanation.fromJson(payload);
      if (!result.generatedByAi || result.vocabId != vocabId) {
        throw const FormatException('AI metadata mismatch');
      }
      return result;
    } on Object {
      throw const AiApiException(
        'AI trả về dữ liệu không hợp lệ. Dữ liệu từ điển vẫn được giữ nguyên.',
        code: 'INVALID_RESPONSE',
      );
    }
  }
}

String _friendlyError(String? code) => switch (code) {
  'RATE_LIMITED' => 'Bạn thao tác quá nhanh. Hãy thử lại sau ít phút.',
  'QUOTA_EXCEEDED' => 'Đã hết lượt giải thích AI hôm nay.',
  'SERVICE_NOT_CONFIGURED' => 'AI chưa được cấu hình trên máy chủ.',
  'SERVICE_TIMEOUT' => 'AI xử lý quá lâu. Hãy thử lại sau.',
  _ => 'AI tạm thời không khả dụng. Hãy thử lại sau.',
};

final aiExplanationRepositoryProvider = Provider<AiExplanationRepository>((
  ref,
) {
  const baseUrl = String.fromEnvironment('API_BASE_URL');
  final client = http.Client();
  ref.onDispose(client.close);
  return ApiAiExplanationRepository(
    ref.watch(authRepositoryProvider),
    client,
    baseUrl,
  );
});
