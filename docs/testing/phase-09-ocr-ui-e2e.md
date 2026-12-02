# Phase 09 — OCR UI E2E (HL-09-03)

Ngày chạy: 2026-11-22 (Asia/Saigon).

## Phạm vi và môi trường

- PaddleOCR tag `v3.7.0`, PaddlePaddle `3.3.1` CPU, PP-OCRv6 medium.
- Backend FastAPI local tại `127.0.0.1:8000`, `OCR_PROVIDER=paddleocr`, timeout 120 giây, MKL-DNN tắt.
- Firebase Auth/Firestore Emulator cô lập với project `demo-hanlearn`; không dùng credential production.
- Flutter Web release tại `127.0.0.1:3002`; Android debug trên Android 15/API 35 AVD.
- Ảnh `00009282.jpg` lấy từ repository PaddleOCR v3.7.0 (Apache-2.0), 700×350. Ảnh chỉ được giữ trong memory của request và không được ghi vào lịch sử quét.

## Kết quả thực tế

| Target | Luồng quan sát | Kết quả |
| --- | --- | --- |
| Web release | đăng nhập → chọn JPEG → preview → bấm nhận dạng | PASS; HTTP 200, 25 vùng chữ, backend 19.371 giây ở lượt ghi nhận |
| Web release | cảnh báo confidence thấp → sửa toàn bộ text thành `学习` → xác nhận | PASS; URL dictionary chứa đúng query `学习` |
| Web release | mở mục `学习 / xué xí / học; tìm hiểu` → lưu | PASS; nút đổi từ `Lưu từ` thành `Bỏ lưu` |
| Android debug | đăng nhập → Photo Picker → preview → bấm nhận dạng | PASS; 25 vùng chữ, backend 53.225 giây trên AVD, không timeout/crash |
| Flutter chung | repository multipart/token/retry/lỗi và Scanner Result/Edit | PASS trong full test suite 37/37; cùng codebase chạy Web/Android |

Android AVD chậm hơn Web do tài nguyên emulator, nhưng vẫn dưới giới hạn client 125 giây và backend 120 giây. Kết quả này là smoke tích hợp UI/service; CER và phân phối latency trên tập cố định thuộc HL-09-04 đến HL-09-06.

## Lỗi phát hiện và cách khóa

Firebase Emulator trên máy chỉ lắng nghe IPv4. Web trước đó dùng `localhost`, tạo phiên cache nhưng không refresh được ID token sau khi emulator khởi động lại. `FirebaseBootstrap` đã đổi Web emulator host thành `127.0.0.1`; Android giữ `10.0.2.2`. Sau rebuild, đăng nhập, lấy token, OCR, tra và lưu đều qua.

## Gate đã chạy

- `flutter analyze`: PASS.
- `flutter test`: PASS, 37/37.
- `flutter build web --release --dart-define=USE_FIREBASE_EMULATOR=true --dart-define=API_BASE_URL=http://127.0.0.1:8000`: PASS.
- `flutter build apk --debug --dart-define=USE_FIREBASE_EMULATOR=true --dart-define=API_BASE_URL=http://10.0.2.2:8000`: PASS.
- Web và Android gọi cùng route OCR thật; log backend quan sát `POST /api/v1/ocr/recognize` trả 200.
