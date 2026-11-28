# Quyết định AI provider Phase 10 — Gemini

Ngày khóa: 2026-11-28. Issue: `HL-10-01`.

## Quyết định

- Provider: Google Gemini Developer API qua contract OpenAI-compatible.
- Base URL duy nhất được phép: `https://generativelanguage.googleapis.com/v1beta/openai`.
- Model hiện hành: `gemini-3.5-flash-lite` (được người dùng đổi ngày 2026-11-28 để gỡ blocker HL-10-02).
- Backend Python là nơi duy nhất đọc `AI_API_KEY`; Flutter chỉ gọi HanLearn API bằng Firebase ID token.
- Provider chỉ bật khi `AI_PROVIDER=gemini-openai`. Mặc định `disabled` tiếp tục trả `503 SERVICE_NOT_CONFIGURED`.
- Request giải thích sẽ dùng structured output và `reasoning_effort=low`; không bật Search grounding hoặc tool trả phí.

Google công bố endpoint OpenAI-compatible, Bearer authentication, chat completions và structured output tại [Gemini OpenAI compatibility](https://ai.google.dev/gemini-api/docs/openai). Model và giá được đối chiếu tại [Gemini API pricing](https://ai.google.dev/gemini-api/docs/pricing#gemini-3.8-flash). Rate limit phụ thuộc model, project và usage tier; RPM/TPM/RPD hiện hành phải xem trong [Google AI Studio rate limits](https://ai.google.dev/gemini-api/docs/rate-limits), không hardcode quota upstream vào repository.

## Chi phí và quota ứng dụng

Ngày 2026-11-28, Standard paid tier của Gemini 3.8 Flash công bố giá đến hết 2026 là USD 0,75/1M input token và USD 3,75/1M output token, gồm thinking token; Free tier được ghi là miễn phí nhưng dữ liệu có thể được dùng để cải thiện sản phẩm. Giá đổi từ 2027, nên phải kiểm lại trước release/ước tính chi phí.

HanLearn giữ quota bảo vệ riêng ở backend: 2 request/phút và 20 request/ngày cho mỗi UID đã xác minh. Đây không thay thế quota project của Google. Limiter in-memory chỉ phù hợp demo một process; phải dùng store atomic dùng chung trước multi-instance.

## Phụ lục thay đổi model HL-10-02

Quyết định HL-10-01 ban đầu khóa `gemini-3.8-flash`, nhưng smoke thật liên tục timeout/503. Ngày 2026-11-28, người dùng chủ động đổi `.env` sang `gemini-3.5-flash-lite` và yêu cầu tiếp tục. Allowlist, secret boundary, quota ứng dụng, structured output và tiêu chí nghiệm thu thật giữ nguyên; giá phải được đối chiếu lại trước release thay vì tái sử dụng con số của model cũ.

## Secret và kiểm chứng ngày khóa

- Người dùng ban đầu đặt key nhầm vào `.env.example`. Cấu hình đã được chuyển sang `.env` bị Git ignore và file mẫu được khôi phục không chứa giá trị thật.
- Settings dùng `SecretStr`, không đưa key vào repr/log/error và từ chối URL khác host/path chính thức để tránh gửi Bearer token sang endpoint tùy ý.
- `GET /models` bằng key thật: PASS, 65 model; danh sách chứa `models/gemini-3.8-flash`.
- Hai smoke chat tối thiểu bằng `gemini-3.8-flash` không trả kết quả trong 90 giây và bị client hủy. Đây là blocker thực nghiệm cho `HL-10-02`, không được ghi là API inference đã pass. Provider phải đặt `reasoning_effort=low`, timeout 30 giây, map timeout an toàn và thử lại có giới hạn trước khi UI được bật.

## Không thay đổi dữ liệu chuẩn

Gemini chỉ tạo giải thích/ví dụ có nhãn AI dựa trên Hanzi, Pinyin và nghĩa Việt đã xác minh từ corpus. Output không ghi đè từ điển, không tự được coi là nguồn ngôn ngữ chuẩn và phải qua rubric thủ công ở `HL-10-05`.
