# Cấu hình adapter OCR và AI

Ngày cập nhật: 2026-11-28 · Issues `HL-06-06`, `HL-09-02`, `HL-10-01`, `HL-10-02`

## Trạng thái hiện tại

Phase 09 đã nối PaddleOCR nội bộ thật cho `POST /api/v1/ocr/recognize`. Phase 10 đã hiện thực `GeminiAiProvider` OpenAI-compatible; provider chỉ hoạt động khi cấu hình hợp lệ và inference thật vượt smoke gate. Cả hai route đều yêu cầu Firebase ID token.

`GET /health` chỉ là liveness của FastAPI (`{"status":"ok"}`), không phải readiness của OCR/AI. Không dùng endpoint này để tuyên bố provider đã sẵn sàng.

## Biến môi trường backend

Sao chép `.env.example` thành `.env` cục bộ hoặc dùng secret store của môi trường deploy. Không commit `.env` hay giá trị key thật.

| Biến | Mặc định/mục đích | Trạng thái hiện tại |
|---|---|---|
| `OCR_PROVIDER` | `disabled` an toàn; đặt `paddleocr` để bật | Đã điều khiển provider thật |
| `OCR_DEVICE` | `cpu` | Baseline Phase 09 chỉ chấp nhận CPU |
| `OCR_VERSION` | `PP-OCRv6` | Model family đã khóa |
| `OCR_DETECTION_MODEL` | `PP-OCRv6_medium_det` | Model thật đã tải/hash |
| `OCR_RECOGNITION_MODEL` | `PP-OCRv6_medium_rec` | Model thật đã tải/hash |
| `OCR_MODEL_CACHE_DIR` | `.cache/paddleocr` | Bị Git ignore; có thể trỏ sang ổ dữ liệu |
| `OCR_CPU_THREADS` | 6, giới hạn 1–32 | Truyền cho PaddleX runtime |
| `OCR_DETECTION_LIMIT_SIDE_LEN` | 960, giới hạn 320–4000 | Resize theo `max` trước detection |
| `OCR_ENABLE_MKLDNN` | `false` | Phải tắt trên Paddle 3.3.1 Windows CPU |
| `OCR_TIMEOUT_SECONDS` | 1–120 giây, mặc định 120 | Bao gồm chờ hàng đợi và inference |
| `OCR_SERVICE_URL` | Endpoint service OCR ngoài tương lai | Chưa có HTTP adapter |
| `OCR_SERVICE_API_KEY` | Credential OCR ngoài tương lai | Chưa sử dụng; không đưa vào Flutter |
| `MAX_IMAGE_BYTES` | 8 MiB | Đang được API OCR thực thi |
| `MAX_IMAGE_PIXELS` | 20 triệu pixel | Đang được API OCR thực thi |
| `AI_PROVIDER` | `disabled`; đặt `gemini-openai` để bật | Cổng explicit, không tự bật chỉ vì có key |
| `AI_API_BASE_URL` | Endpoint Gemini OpenAI-compatible chính thức | Bắt buộc HTTPS host/path allowlist khi bật |
| `AI_API_KEY` | API key server-side kiểu `SecretStr` | Chỉ `.env` ignored/secret store; không đưa vào Flutter/log |
| `AI_MODEL` | `gemini-3.5-flash-lite` | Model Phase 10 được người dùng đổi để gỡ blocker latency/503 |
| `AI_TIMEOUT_SECONDS` | 1–120 giây, mặc định 30 | Provider map timeout thành lỗi an toàn |
| `AI_RETRY_ATTEMPTS` | 1–2, mặc định 2 | Chỉ retry network/5xx; timeout/429 không retry |
| `AI_REQUESTS_PER_MINUTE` | Mặc định 2/UID | Đang áp bằng limiter in-memory một process |
| `AI_REQUESTS_PER_DAY` | Mặc định 20/UID | Đang áp bằng limiter in-memory một process |

Chỉ điền URL/key không tự bật provider. OCR cần `OCR_PROVIDER=paddleocr`; AI cần `AI_PROVIDER=gemini-openai` và đủ URL/key/model hợp lệ. `create_app()` chỉ load model OCR một lần khi được bật; model binary không nằm trong Git. Cài môi trường OCR riêng bằng `python -m pip install -r backend/requirements-ocr.lock`.

Trên PaddlePaddle 3.3.1 Windows CPU, upstream issue [#79749](https://github.com/PaddlePaddle/Paddle/issues/79749) xác nhận OneDNN không xử lý một PIR double-array attribute của PP-OCRv6. HanLearn pin `OCR_ENABLE_MKLDNN=false`; bật lại sẽ bị Settings/test ngăn ở baseline cho đến khi upstream wheel có fix đã kiểm chứng. Không vá wheel và không tắt TLS verification.

## Ràng buộc adapter thật

- OCR: gửi JPEG/PNG đã qua validation; không tin MIME/extension; giới hạn byte/pixel, timeout và map lỗi provider sang `503/504`. Không log token, key hoặc payload ảnh; không lưu ảnh lâu dài mặc định. WebP chỉ được preview/nhập tay ở Phase 06, chưa thuộc OCR API contract.
- AI: nhận `vocabId` rồi lấy Hanzi/Pinyin/nghĩa từ corpus backend; không tin dữ liệu chuẩn do client gửi. Validate structured output, tối đa ba ví dụ, gắn `generatedByAi=true`, không ghi đè từ điển. Chỉ retry một lần với network/5xx; không retry timeout/429.
- Multi-instance: thay limiter in-memory bằng store dùng chung có thao tác atomic trước production nhiều instance; quota phải theo UID đã xác minh.
- Secret: dùng biến môi trường/secret manager, xoay key khi lộ; redact Authorization và provider headers khỏi log. Flutter chỉ nhận `API_BASE_URL` công khai.

## Timeout và lỗi client

| HTTP/code | Ý nghĩa | Hành động UI |
|---|---|---|
| `413 IMAGE_TOO_LARGE` | Vượt byte/pixel | Chọn ảnh nhỏ hơn hoặc nhập tay |
| `415 UNSUPPORTED_IMAGE` | Không phải JPEG/PNG hợp lệ | Chọn định dạng hỗ trợ |
| `422 INVALID_IMAGE` | File rỗng/hỏng | Chọn ảnh khác hoặc nhập tay |
| `429 RATE_LIMITED` / `QUOTA_EXCEEDED` | Vượt quota AI | Giữ từ điển, thử lại sau |
| `503 SERVICE_NOT_CONFIGURED` | Chưa nối provider | Hiện trạng thái chưa cấu hình; không retry nền |
| `503 SERVICE_UNAVAILABLE` | Provider lỗi tạm thời | Giữ luồng nhập tay/từ điển |
| `504 SERVICE_TIMEOUT` | Quá timeout | Cho người dùng thử lại có chủ đích |

Không retry vô hạn. OCR/AI lỗi không được làm mất nội dung người dùng đã nhập/sửa và không được biến fallback từ điển thành nội dung “AI”.

## Kiểm tra trước khi bật provider

1. Chạy contract tests bằng mock và xác nhận adapter mặc định trả 503.
2. Dùng credential test riêng, kiểm auth/timeout/invalid output/quota và log redaction.
3. Chạy service thật trên Flutter Web và Android; lưu provider/model version cùng evidence.
4. Chỉ thay nhãn “chưa được cấu hình” sau khi Phase 09/10 đạt DoD bằng service thật. Cập nhật contract, `.env.example`, test và tài liệu trong cùng issue.

Smoke backend với provider thật, dùng ảnh JPEG/PNG cục bộ và cache ngoài repo:

```powershell
.\.venv-ocr\Scripts\python.exe -m backend.scripts.smoke_paddleocr `
  path\to\sample.jpg `
  --cache-dir D:\ModelCache\HanLearn\PaddleX
```

Script chỉ override Firebase auth trong process smoke cục bộ; API chạy bình thường vẫn bắt buộc ID token hợp lệ.
