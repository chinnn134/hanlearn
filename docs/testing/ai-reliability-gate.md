# AI reliability gate — HL-10-03

Ngày chạy: 2026-11-28 (Asia/Saigon). Model: `gemini-3.5-flash-lite`. Trạng thái: **PASS**.

## Cổng đã kiểm

- Structured JSON bị khóa bằng JSON Schema và Pydantic `extra=forbid`; giải thích tối đa 1000 ký tự, 1–3 ví dụ, từng field có giới hạn.
- Backend chỉ lấy Hanzi/Pinyin/nghĩa chuẩn từ corpus theo `vocabId`; UID không được gửi tới Gemini và output không ghi đè corpus.
- Timeout provider không retry để tránh request nền kéo dài. Lỗi network hoặc HTTP `500/502/503/504` chỉ retry một lần sau 200 ms; `429` và lỗi client không retry.
- Rate limit mặc định 2 request/phút và quota rolling 20 request/24 giờ cho mỗi UID. Response `429` trả `Retry-After`; test xác nhận UID khác không dùng chung quota và cửa sổ 24 giờ hết hạn đúng.
- Log provider chỉ chứa model, attempt, status và latency; test xác nhận không có API key, UID hoặc context/prompt.
- Lỗi provider được map thành `503/504`; dữ liệu từ điển vẫn độc lập và client có thể fallback mà không mất nội dung chuẩn.

## Bằng chứng

- Test trọng tâm backend: 32 pass trước full suite.
- Smoke thật sau reliability change: PASS trong khoảng 1439 ms, 2 ví dụ hợp lệ, retry tối đa 2 attempts.
- Secret scan và full suite được chạy trước commit; key thật chỉ ở `.env` ignored.

Limiter in-memory chỉ đạt cho demo một process. Trước khi chạy nhiều backend instance, phải thay bằng store atomic dùng chung; không được tuyên bố quota production multi-instance từ bằng chứng này.
