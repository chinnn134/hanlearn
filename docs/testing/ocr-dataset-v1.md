# OCR dataset v1 — bằng chứng khóa tập HL-09-04

Ngày khóa: 2026-11-23 (Asia/Saigon).

## Phạm vi

`hanlearn-synthetic-v1` gồm đúng 200 ảnh PNG 800×480 chữ Hán giản thể in do dự án tự sinh. Đây là tập để khóa pipeline, kiểm CER/latency và so sánh điều kiện có kiểm soát; không phải bằng chứng chất lượng ảnh camera thực tế.

| Điều kiện | Dev | Test | Tổng |
| --- | ---: | ---: | ---: |
| clear | 32 | 8 | 40 |
| multiline | 32 | 8 | 40 |
| low_contrast | 32 | 8 | 40 |
| blur | 32 | 8 | 40 |
| skew | 32 | 8 | 40 |
| **Tổng** | **160** | **40** | **200** |

Split được tạo cố định trước khi chạy OCR. Mỗi ảnh có nội dung đánh số riêng; không có file trùng hash hoặc crop của cùng ảnh nằm ở hai split. Test split không được dùng để chọn preprocessing/model rồi tiếp tục báo như đánh giá cuối độc lập.

## Nguồn, quyền dùng và font

- Text do dự án tự soạn, không lấy prediction OCR làm ground truth.
- Ảnh do script dự án render, không chứa dữ liệu cá nhân.
- Font `NotoSansSC-VF.ttf`, phân phối theo SIL OFL 1.1; font không commit vào repository.
- SHA-256 font khóa: `763146584cf0710223441356b4395e279021b0806c196614377a7a0174ae074a`.
- Google Fonts Git clone bị chuỗi CA cục bộ chặn; dự án không tắt TLS verification và dùng file Noto Sans SC đã cài, đúng hash trên.

## Artifact và kiểm tra

- `manifest.csv` SHA-256: `f1244895bae10dc7b5f79b2ce3bc38dc4ae903a9733a5d7738e670d72b7e093b`.
- `ground_truth.csv` SHA-256: `330b9b0d36081c48e08bb94e21e8cc6b5227bf9fca91cea5023c5f3441444cb5`.
- 200 ảnh + 2 CSV: 6,998,493 bytes.
- Fingerprint toàn bộ file theo `SHA256 + relative path`: `3651a604f6da7499d392a0bb1a94b83a9abf25862e3b12e17375122ee1e72f44`.
- Chạy generator hai lần cho fingerprint giống nhau.
- Validator xác nhận 200 ID duy nhất, 160/40, 5 nhóm cân bằng, liên kết ground truth và hash từng ảnh.
- Đã kiểm trực quan tối thiểu một ảnh mỗi nhóm: chữ đúng font, multiline không cắt, low contrast/blur/skew thể hiện đúng điều kiện.

## Lệnh tái lập

```powershell
.venv-ocr\Scripts\python.exe ai\datasets\generate_synthetic.py
.venv-ocr\Scripts\python.exe ai\datasets\validate_dataset.py
.venv\Scripts\python.exe -m ruff check ai\datasets
.venv\Scripts\python.exe -m ruff format --check ai\datasets
```

Pillow được khóa ở `12.2.0` trong `backend/requirements-ocr.lock`. Dataset camera thật là phần mở rộng riêng cần ảnh tự chụp/được phép; không được gộp âm thầm vào `synthetic-v1` hoặc gọi kết quả synthetic là chất lượng camera.
