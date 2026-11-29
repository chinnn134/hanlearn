# Phase 09 — gate tích hợp OCR thật (HL-09-07)

Ngày chạy: 2026-11-23 (Asia/Saigon). Kết luận: **PASS — Phase 09 đạt DoD cục bộ**.

## Bằng chứng chức năng

- Web release và Android 15/API 35 đã chạy luồng ảnh → PaddleOCR thật → xem vùng/confidence → sửa text → xác nhận → tra/lưu ở HL-09-03. Web và Android gọi cùng FastAPI route có Firebase ID token; ảnh không được lưu mặc định. Chi tiết: `phase-09-ocr-ui-e2e.md`.
- Gate lần này chạy provider thật qua FastAPI cho 5 ảnh dev đại diện `clear`, `multiline`, `low_contrast`, `blur`, `skew`: 5/5 HTTP 200, edit error 0, đúng provider/version. Ảnh hỏng trả `422 INVALID_IMAGE`; MIME không hỗ trợ trả `415 UNSUPPORTED_IMAGE`.
- Flutter repository kiểm multipart/token, refresh 401 đúng một lần, từ chối WebP trước network và che URL/exception khi mất mạng. Scanner giữ ảnh sau lỗi và cho retry thành công. Đây là code Flutter dùng chung cho Web/Android; hai target đều được build lại.
- API unit/contract kiểm auth, byte/pixel/MIME/corrupt, timeout 504, unavailable 503, hàng đợi đơn và singleton. Mock chỉ dùng cho nhánh lỗi/contract; kết luận OCR thành công dựa trên provider/API/UI chạy thật.

## Metrics và giới hạn

- `hanlearn-synthetic-v1`: 200 ảnh, 160 dev/40 test, 5 nhóm cân bằng; manifest/ground truth/hash cố định.
- Baseline PaddleOCR: 200/200 success, failure 0%, raw/normalized CER 0, median 6.476,5 ms, p95 7.623,1 ms. Raw predictions SHA-256 `2c90ef60384fc7527e88589de5d42a0651201f848270629df108dfb94c5644a4`.
- OpenCV gray+CLAHE chỉ thử trên dev, không dùng test để chọn: CER/failure giữ 0; median inference giảm 37,64%, p95 giảm 32,09%; preprocessing overhead median 5,173 ms. Biến thể không được bật mặc định.
- CER 0 là ceiling effect của tập synthetic một font/layout được kiểm soát. Chưa có dữ liệu camera có quyền dùng, nên không suy diễn thành chất lượng camera hoặc khả năng tổng quát. Phase 11 phải bổ sung tập camera trước kết luận thực tế.

## Gate tự động và artifact

| Hạng mục | Kết quả |
| --- | --- |
| Backend Python/OCR env | Ruff format/check PASS; pytest **41/41**; `pip check` PASS |
| Evaluation/experiments | Ruff PASS; evaluator deterministic; dataset validator 200/200 PASS |
| Flutter shared code | Dart format PASS; analyze PASS; tests **39/39** |
| Flutter Web | release build PASS 99,4 giây; HTTP smoke 200; `main.dart.js` 3.522.194 bytes, SHA-256 `d3fd4e9b24490f973b97c3130a37ebf82ac8de407f6b03027b8da32c6f58a75d` |
| Flutter Android | debug APK PASS 142,0 giây; install/launch trên AVD PASS, PID 3726; 170.418.513 bytes, SHA-256 `f043c6f32dab1c70b5173aa9d229dc684c4adb9addc80ec637926e1fc355c983` |
| Real API gate | 5/5 condition PASS; artifact SHA-256 `b3c23189815c0094739732cdedb2024b4f2bde4c3c4040b465753d7c4f72591e` |

Build dùng `USE_FIREBASE_EMULATOR=true`, Web API `http://127.0.0.1:8000`, Android Emulator API `http://10.0.2.2:8000`. Android cleartext chỉ nằm trong debug source set; release vẫn yêu cầu HTTPS. Không push và chưa tạo tag phát hành.

## Quyết định gate

Phase 09 đạt DoD: OCR thật chữ giản thể in đã nối qua backend Python đến cả Flutter Web/Android, cho sửa rồi tra/lưu, có dataset/metrics/raw artifact tái lập và xử lý lỗi có kiểm soát. Bản dự án vẫn là `0.8.0-core`, chưa phải MVP cuối vì Phase 10 AI thật và Phase 11 nghiệm thu/release chưa hoàn thành.
