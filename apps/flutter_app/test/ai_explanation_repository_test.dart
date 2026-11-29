import 'dart:convert';

import 'package:flutter_app/features/auth/auth_session.dart';
import 'package:flutter_app/features/dictionary/ai_explanation_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class AiTokenAuthRepository implements AuthRepository {
  final requests = <bool>[];

  @override
  Stream<AuthIdentity?> authStateChanges() => const Stream.empty();

  @override
  Future<String> getIdToken({bool forceRefresh = false}) async {
    requests.add(forceRefresh);
    return forceRefresh ? 'refreshed-token' : 'firebase-token';
  }

  @override
  Future<void> register({
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> signOut() async {}
}

http.Response jsonResponse(
  Object payload,
  int statusCode, {
  Map<String, String>? headers,
}) => http.Response.bytes(
  utf8.encode(jsonEncode(payload)),
  statusCode,
  headers: {'content-type': 'application/json; charset=utf-8', ...?headers},
);

Map<String, dynamic> successPayload() => {
  'vocabId': 'ocd-test',
  'explanationVi': 'Giải thích dễ hiểu.',
  'examples': [
    {
      'zh': '我学习中文。',
      'pinyin': 'Wǒ xuéxí Zhōngwén.',
      'vi': 'Tôi học tiếng Trung.',
    },
  ],
  'radicalNoteVi': null,
  'generatedByAi': true,
  'providerVersion': 'gemini-openai|gemini-3.5-flash-lite',
  'request_id': 'request-test',
};

void main() {
  test(
    'AI repository sends only vocab/context and decodes labeled output',
    () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/ai/explain');
        expect(request.headers['authorization'], 'Bearer firebase-token');
        expect(jsonDecode(request.body), {
          'vocabId': 'ocd-test',
          'contextZh': '我学习中文。',
        });
        return jsonResponse(successPayload(), 200);
      });

      final result = await ApiAiExplanationRepository(
        AiTokenAuthRepository(),
        client,
        'https://api.example',
      ).explain('ocd-test', contextZh: '  我学习中文。  ');

      expect(result.generatedByAi, isTrue);
      expect(result.examples.single.zh, '我学习中文。');
      expect(result.providerVersion, 'gemini-openai|gemini-3.5-flash-lite');
    },
  );

  test('AI repository refreshes an expired token only once', () async {
    final auth = AiTokenAuthRepository();
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      if (calls == 1) {
        return jsonResponse({
          'detail': {'code': 'UNAUTHENTICATED', 'message': 'Token hết hạn.'},
        }, 401);
      }
      expect(request.headers['authorization'], 'Bearer refreshed-token');
      return jsonResponse(successPayload(), 200);
    });

    final result = await ApiAiExplanationRepository(
      auth,
      client,
      'https://api.example',
    ).explain('ocd-test');

    expect(result.explanationVi, isNotEmpty);
    expect(calls, 2);
    expect(auth.requests, [false, true]);
  });

  test(
    'AI repository maps quota and exposes Retry-After without server text',
    () async {
      final repository = ApiAiExplanationRepository(
        AiTokenAuthRepository(),
        MockClient(
          (_) async => jsonResponse(
            {
              'detail': {
                'code': 'QUOTA_EXCEEDED',
                'message': 'private server detail',
              },
            },
            429,
            headers: {'retry-after': '3600'},
          ),
        ),
        'https://api.example',
      );

      await expectLater(
        repository.explain('ocd-test'),
        throwsA(
          isA<AiApiException>()
              .having((error) => error.code, 'code', 'QUOTA_EXCEEDED')
              .having((error) => error.retryAfterSeconds, 'retryAfter', 3600)
              .having(
                (error) => error.message,
                'message',
                'Đã hết lượt giải thích AI hôm nay.',
              ),
        ),
      );
    },
  );

  test(
    'AI repository rejects mismatched or malformed provider output',
    () async {
      final payload = successPayload()..['vocabId'] = 'other-word';
      final repository = ApiAiExplanationRepository(
        AiTokenAuthRepository(),
        MockClient((_) async => jsonResponse(payload, 200)),
        'https://api.example',
      );

      await expectLater(
        repository.explain('ocd-test'),
        throwsA(
          isA<AiApiException>().having(
            (error) => error.code,
            'code',
            'INVALID_RESPONSE',
          ),
        ),
      );
    },
  );
}
