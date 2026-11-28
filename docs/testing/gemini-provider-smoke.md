# Gemini provider smoke — HL-10-02

Ngày chạy: 2026-11-28 (Asia/Saigon). Trạng thái: **PASS — inference thật qua provider và route FastAPI thành công**.

## Phần đã đạt

- Key thật xác thực `GET /models`: PASS, endpoint trả 65 model; model hiện hành `gemini-3.5-flash-lite` có trong danh sách.
- `.env` bị Git ignore; key không xuất hiện trong tracked diff, log hoặc error do HanLearn tạo.
- Python dùng `truststore`/Windows system CA; không tắt TLS verification.
- `GeminiAiProvider` gửi dữ liệu corpus đã xác minh, không gửi UID, dùng `reasoning_effort=low`, giới hạn 600 output token và yêu cầu JSON Schema.
- Unit/contract kiểm structured output, prompt, provider version, timeout, invalid response và factory explicit.

## Lượt gọi thật

1. Hai smoke OpenAI-compatible tối thiểu trước provider, timeout 90 giây.
2. Provider lần đầu bị `CERTIFICATE_VERIFY_FAILED` từ certifi do HTTPS inspection cục bộ; sửa bằng system trust store, không dùng `verify=false`.
3. Sau TLS fix, request đúng provider timeout 30 giây và được map thành `AiServiceTimeout`/HTTP 504 ở API.
4. Thêm giới hạn output; tham số `store=false` không được endpoint chấp nhận nên trả 400 và đã bị loại khỏi payload.
5. Lượt cuối với payload hợp lệ trả HTTP 503 sau khoảng 2 giây; provider map thành `AiServiceUnavailable`/API 503 mà không lộ response/key.
6. Lượt kiểm tra lại sau khi hoàn tất test cục bộ vẫn timeout sau 30 giây và được map thành `AiServiceTimeout`; không phát sinh retry tiếp theo.

Google mô tả 503 là tình trạng service tạm thời quá tải. Không tự retry vô hạn và không đổi model âm thầm. HL-10-02 chỉ được commit/đóng khi một API call thật trả structured output hợp lệ qua provider/backend.

## Gỡ blocker bằng model được người dùng chọn

Người dùng đổi `.env` sang `gemini-3.5-flash-lite` và yêu cầu tiếp tục HL-10-02. Sau khi cập nhật allowlist/config/test:

- `GET /models`: PASS, 65 model, model chọn có mặt.
- Provider smoke thật: PASS khoảng 2,6 giây; JSON Schema hợp lệ, 2 ví dụ, `providerVersion=gemini-openai|gemini-3.5-flash-lite`.
- Route `POST /api/v1/ai/explain` qua FastAPI với auth dependency kiểm thử: HTTP 200 khoảng 11,8 giây tính cả khởi tạo app/OCR; `generatedByAi=true`, 2 ví dụ, provider version và request ID hợp lệ.

Không ghi nội dung AI sinh ra vào tài liệu/log; chỉ ghi metadata kiểm chứng. Key không xuất hiện trong output, diff hoặc Git.
