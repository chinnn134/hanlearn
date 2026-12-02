# HanLearn 0.8.0-core — ghi chú bàn giao

Ngày chốt: 2026-11-22

Phạm vi: Phase 00–08

Trạng thái: core đã kiểm chứng cục bộ; chưa phải MVP hoàn chỉnh; chưa tạo tag Git.

## Thành phần bàn giao

- Flutter Web release bundle và Flutter Android debug APK từ cùng codebase.
- Backend Python/FastAPI cho health, Dictionary, hợp đồng OCR và AI.
- Firebase Auth/Firestore/Rules; local demo dùng project cô lập `demo-hanlearn`.
- Corpus 500 mục có provenance; Saved Words, Flashcard, Quiz, lịch ôn và Dashboard.
- Scanner chọn/chụp/preview ảnh cục bộ. Người dùng phải nhập hoặc dán chữ Hán thủ công rồi mới tra cứu.

## Cách chạy và luồng demo

Làm theo `docs/demo/core-local-demo.md` để chạy bốn terminal Firebase Emulator, backend, Web và Android. Luồng core được nghiệm thu là đăng nhập → nhập/dán chữ → tra → lưu → Flashcard/Quiz/lịch ôn → Dashboard → đăng xuất/đăng nhập lại.

## Artifact và môi trường

| Thành phần | Nhãn/cấu hình | Trạng thái |
|---|---|---|
| Flutter package | `0.8.0+8` | PASS format/analyze, 33/33 tests |
| Web | release bundle, local API/Firebase Emulator | PASS build; index/JS HTTP 200; Chrome sạch |
| Android | debug APK local-demo, Android 15/API 35 | PASS build/install/launch; `versionName=0.8.0`, `versionCode=8` |
| Backend | Python 3.13, FastAPI local | PASS Ruff, 30/30 pytest, pip check |
| Firestore Rules | Auth/Firestore Emulator, hai UID + guest | PASS 7/7 |

Android artifact cuối: `apps/flutter_app/build/app/outputs/flutter-apk/app-debug.apk`, 170.415.117 bytes, SHA-256 `F8F6E411A80BEE7FF731EC76F3F0F245E80426A93162E5FEC107006862C73F4A`. Artifact build bị Git ignore, không đưa binary vào commit. Bằng chứng smoke trước khi đổi nhãn phiên bản nằm tại `docs/testing/phase-08-web-smoke.md` và `docs/testing/phase-08-android-smoke.md`; HL-08-04 đã cài đè artifact cuối và xác minh process chạy.

## Giới hạn và điều kiện phát hành

- OCR thật **NOT INTEGRATED / NOT VERIFIED**. Backend mặc định trả `503 SERVICE_NOT_CONFIGURED`; chưa có CER/latency service thật.
- AI thật **NOT INTEGRATED / NOT VERIFIED**. Chưa chọn provider/model và chưa nhận API key; không có kết quả AI nào được dùng làm dữ liệu chuẩn.
- Chưa public host Web/backend. Nếu public phải dùng HTTPS, CORS origin cụ thể, Firebase verifier production, secret store và đồng hồ hệ thống chính xác.
- APK hiện là debug local-demo; release Android không cho cleartext và cần backend HTTPS.
- `flutter test --platform chrome` còn vướng runner treo ở `loading`; widget tests VM và live Chromium E2E/smoke là bằng chứng đã dùng.
- Không tạo tag `v1.0.0-mvp`. Chỉ được dùng nhãn đó sau OCR thật, AI API thật và Phase 11 đều đạt DoD.

## Cổng tiếp theo

Phase 09 giữ `BLOCKED` cho đến khi có OCR service thật với endpoint, auth, response schema và giới hạn; hoặc model nội bộ có version/cấu hình máy rõ. Không dùng mock để gỡ blocker.
