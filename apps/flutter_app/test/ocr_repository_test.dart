import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_app/features/auth/auth_session.dart';
import 'package:flutter_app/features/scanner/image_selection_service.dart';
import 'package:flutter_app/features/scanner/ocr_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class OcrTokenAuthRepository implements AuthRepository {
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

SelectedImage image({String mimeType = 'image/png'}) => SelectedImage(
  bytes: Uint8List.fromList(const [0x89, 0x50, 0x4e, 0x47]),
  fileName: 'hanzi.png',
  mimeType: mimeType,
  width: 1,
  height: 1,
);

Map<String, dynamic> successPayload() => {
  'text': '学习',
  'detections': [
    {
      'text': '学习',
      'confidence': 0.96,
      'box': [
        [0, 0],
        [1, 0],
        [1, 1],
        [0, 1],
      ],
    },
  ],
  'processing_time_ms': 42,
  'provider_version': 'paddleocr-3.7.0',
  'request_id': 'request-test',
};

http.Response jsonResponse(Object payload, int statusCode) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(payload)),
      statusCode,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

void main() {
  test('multipart OCR sends Firebase token and decodes detections', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/ocr/recognize');
      expect(request.headers['authorization'], 'Bearer firebase-token');
      expect(
        request.headers['content-type'],
        startsWith('multipart/form-data'),
      );
      final body = utf8.decode(request.bodyBytes, allowMalformed: true);
      expect(body, contains('name="image"'));
      expect(body, contains('filename="hanzi.png"'));
      expect(body, contains('content-type: image/png'));
      return jsonResponse(successPayload(), 200);
    });
    final result = await ApiOcrRepository(
      OcrTokenAuthRepository(),
      client,
      'https://api.example',
    ).recognize(image());

    expect(result.text, '学习');
    expect(result.detections.single.confidence, 0.96);
    expect(result.processingTimeMs, 42);
  });

  test('OCR refreshes an expired token only once', () async {
    final auth = OcrTokenAuthRepository();
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      if (calls == 1) {
        return jsonResponse({
          'detail': {'message': 'Token hết hạn.'},
        }, 401);
      }
      expect(request.headers['authorization'], 'Bearer refreshed-token');
      return jsonResponse(successPayload(), 200);
    });

    final result = await ApiOcrRepository(
      auth,
      client,
      'https://api.example',
    ).recognize(image());

    expect(result.text, '学习');
    expect(calls, 2);
    expect(auth.requests, [false, true]);
  });

  test('OCR rejects WebP before token or network access', () async {
    final auth = OcrTokenAuthRepository();
    final repository = ApiOcrRepository(
      auth,
      MockClient((_) async => http.Response('{}', 200)),
      'https://api.example',
    );

    await expectLater(
      repository.recognize(image(mimeType: 'image/webp')),
      throwsA(
        isA<OcrApiException>().having(
          (error) => error.message,
          'message',
          'OCR chỉ nhận JPEG hoặc PNG. Hãy chọn ảnh khác.',
        ),
      ),
    );
    expect(auth.requests, isEmpty);
  });

  test('OCR rejects oversized image before token or network access', () async {
    final auth = OcrTokenAuthRepository();
    final repository = ApiOcrRepository(
      auth,
      MockClient((_) async => http.Response('{}', 200)),
      'https://api.example',
    );
    final oversized = SelectedImage(
      bytes: Uint8List(4 * 1000 * 1000 + 1),
      fileName: 'large.png',
      mimeType: 'image/png',
      width: 1,
      height: 1,
    );

    await expectLater(
      repository.recognize(oversized),
      throwsA(isA<OcrApiException>()),
    );
    expect(auth.requests, isEmpty);
  });

  test('OCR maps a non-object response to a controlled error', () async {
    final repository = ApiOcrRepository(
      OcrTokenAuthRepository(),
      MockClient((_) async => jsonResponse(const [], 200)),
      'https://api.example',
    );

    await expectLater(
      repository.recognize(image()),
      throwsA(
        isA<OcrApiException>().having(
          (error) => error.message,
          'message',
          'OCR trả về dữ liệu không hợp lệ.',
        ),
      ),
    );
  });

  test('OCR maps a network failure without exposing the backend URL', () async {
    final repository = ApiOcrRepository(
      OcrTokenAuthRepository(),
      MockClient((request) async {
        throw http.ClientException('Connection refused at ${request.url}');
      }),
      'https://private-backend.example',
    );

    await expectLater(
      repository.recognize(image()),
      throwsA(
        isA<OcrApiException>()
            .having(
              (error) => error.message,
              'message',
              'Không thể kết nối OCR. Kiểm tra mạng rồi thử lại.',
            )
            .having(
              (error) => error.message,
              'does not expose URL',
              isNot(contains('private-backend')),
            ),
      ),
    );
  });
}
