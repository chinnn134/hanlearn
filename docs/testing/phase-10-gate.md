# Phase 10 integration gate — HL-10-06

Ngày đóng gate: 2026-11-28 (Asia/Saigon). Trạng thái: **PASS**.

## Provider, key và schema

- Key thật xác thực `/models`; model hiện hành `gemini-3.5-flash-lite` có trong danh sách và provider/route FastAPI thật trả structured output hợp lệ.
- Key chỉ ở `.env` ignored/`SecretStr`; workspace scan ngoài `.env`, tracked files, diff và staged diff đều 0 match. Flutter chỉ chứa `API_BASE_URL`, không chứa Gemini key.
- URL bị allowlist đúng HTTPS host/path chính thức; máy có HTTPS inspection dùng system trust store, không tắt TLS.
- 30/30 mẫu rubric trả schema hợp lệ; 27 đạt, 3 lỗi nội dung được công bố và không ghi vào corpus.

## Quota, retry và fallback

- Rate limit 2/phút và quota rolling 20/24 giờ theo UID; test xác nhận tách UID, hết hạn cửa sổ và header `Retry-After`.
- Network/5xx chỉ retry một lần; timeout/429 không retry. Log test không chứa key, UID hoặc prompt/context.
- `AI_PROVIDER=disabled` trả `SERVICE_NOT_CONFIGURED`; timeout/unavailable map `504/503`; Flutter giữ nguyên Dictionary Detail, gắn nhãn AI và cho thử lại có chủ đích.
- Limiter in-memory chỉ đạt cho demo một process; multi-instance vẫn phải dùng shared atomic store.

## Full gate

- Backend + evaluation: Ruff PASS, 53 tests PASS, `pip check` PASS.
- Flutter: format/analyze PASS, 44 tests PASS.
- Web release build PASS; `main.dart.js` SHA-256 `3E77597361835BB2189F2CF1DAFE79D8BE5E8754B12C8B7B34FE8009C15F98DC`.
- Android debug APK build/install/launch trên API 35 PASS; package `com.hanlearn.app`, APK SHA-256 `90D89E10C329BCA432B3DDCD84FAD629AC3DDAEF6998749628E871A05818C4D1`.
- Không có crash Android liên quan package trong log kiểm tra. Artifact build bị Git ignore và không commit.

## Bằng chứng liên kết

- Provider smoke: `docs/testing/gemini-provider-smoke.md`.
- Reliability/quota: `docs/testing/ai-reliability-gate.md`.
- Web/Android UI: `docs/testing/phase-10-ai-ui-gate.md`.
- Rubric: `docs/testing/ai-rubric-report.md` và `ai/evaluation/runs/gemini-3.5-flash-lite-v1/`.

Phase 10 đạt DoD cục bộ nhưng toàn dự án vẫn mang version `0.8.0-core`; chưa tag `v1.0.0-mvp` trước Phase 11.
