# OCR datasets

`synthetic-v1` là tập cố định 200 ảnh chữ Hán giản thể in do dự án tự sinh cho Phase 09. Tập này dùng để khóa pipeline, CER và latency; không đại diện cho ảnh camera thực tế.

## Cấu trúc và split

- 160 ảnh `dev`, 40 ảnh `test`; split theo từng nhóm trước khi chạy/tune.
- Mỗi nhóm có 40 ảnh: `clear`, `multiline`, `low_contrast`, `blur`, `skew`.
- Không có crop hoặc bản gần trùng của cùng ảnh nằm ở hai split.
- `manifest.csv` giữ SHA-256 ảnh, nguồn/quyền dùng, điều kiện, split và metadata tái lập.
- `ground_truth.csv` giữ text nguyên văn UTF-8; prediction không được dùng để tạo ground truth.

## Font và quyền dùng

Ảnh được render bằng `NotoSansSC-VF.ttf`, SHA-256 `763146584cf0710223441356b4395e279021b0806c196614377a7a0174ae074a`. Noto Sans SC được Google Fonts phân phối theo SIL Open Font License 1.1. Font không được commit vào repository; ảnh đầu ra và script do dự án tạo. Xem nguồn/quyền tại `docs/requirements/data-sources.md`.

Git download của Google Fonts trên máy chạy bị chặn do CA cục bộ; TLS verification không bị tắt. File font đã cài trên Windows được khóa theo hash ở trên. Muốn tái sinh byte-for-byte phải dùng đúng font hash và Pillow version trong `backend/requirements-ocr.lock`.

## Tái tạo và kiểm tra

```powershell
.venv-ocr\Scripts\python.exe ai\datasets\generate_synthetic.py
.venv-ocr\Scripts\python.exe ai\datasets\validate_dataset.py
```

Tập camera thật vẫn còn thiếu và phải được thu với giấy phép/đồng ý rõ, không chứa dữ liệu cá nhân. Khi thêm dữ liệu camera, dùng manifest riêng, không thay đổi test split `synthetic-v1` âm thầm.

## Chạy baseline và tính CER

```powershell
.venv-ocr\Scripts\python.exe ai\experiments\run_baseline.py `
  --cache-dir D:\ModelCache\HanLearn\PaddleX `
  --output ai\evaluation\runs\baseline-v1\raw_predictions.jsonl `
  --metadata ai\evaluation\runs\baseline-v1\run_metadata.json `
  --split all --resume

.venv-ocr\Scripts\python.exe ai\evaluation\evaluate_cer.py `
  --predictions ai\evaluation\runs\baseline-v1\raw_predictions.jsonl `
  --output ai\evaluation\runs\baseline-v1\metrics
```

`--resume` chỉ bỏ qua `image_id` đã có trong JSONL; evaluator từ chối ID trùng/lạ và image hash không khớp manifest. Kết quả baseline thật được ghi tại `docs/testing/ocr-experiment-report.md`.

Thử nghiệm preprocessing chỉ dùng `--split dev --preprocess gray-clahe`; test split không được dùng để chọn biến thể. Kết quả và quyết định giữ preprocessing tắt mặc định nằm tại `docs/testing/ocr-preprocessing-experiment.md`.
