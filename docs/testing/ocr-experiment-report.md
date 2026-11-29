# PaddleOCR baseline — báo cáo CER/latency HL-09-05

Ngày chạy: 2026-11-23 (Asia/Saigon).

## Cấu hình và phạm vi

- Dataset: `hanlearn-synthetic-v1`, 200 ảnh PNG 800×480, 160 dev/40 test, 5 nhóm cân bằng.
- Provider: PaddleOCR 3.7.0, PaddlePaddle 3.3.1, `PP-OCRv6_medium_det` + `PP-OCRv6_medium_rec`.
- CPU, 6 thread, detection max side 960, MKL-DNN/oneDNN tắt, timeout 120 giây.
- Máy: HP Victus 16-e1xxx, AMD Ryzen 5 6600H (6 core/12 logical), RAM 16,312,909,824 bytes, Windows 11 build 26300, Python 3.13.7.
- Lượt chạy gồm benchmark 5 ảnh và resume 195 ảnh bằng cùng cấu hình. Latency mỗi ảnh bắt đầu sau khi model load; không gồm thời gian load model, client upload hoặc thao tác người dùng.

Raw prediction lưu text, detections, confidence, box, latency, timestamp, image hash và provider version cho từng ảnh. Không có prediction nào được dùng để tạo/sửa ground truth.

## Quy tắc đánh giá

- Raw CER so sánh nguyên chuỗi UTF-8, gồm newline.
- Normalized CER `nfc-whitespace-v1`: Unicode NFC; CRLF/CR thành LF; trim; mọi chuỗi whitespace liên tiếp thành một dấu cách; không đổi phồn thể/giản thể và không xóa dấu câu.
- CER micro = tổng `(S + D + I)` / tổng ký tự ground truth.
- Failure rate báo riêng; ảnh failure không bị biến thành text tùy ý để tính CER.
- P95 dùng nội suy tuyến tính trên latency đã sắp xếp.

## Kết quả thật

| Nhóm | Ảnh | Failure | Raw CER | Normalized CER | Median ms | P95 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| clear | 40 | 0 | 0.0000 | 0.0000 | 5,835.5 | 6,639.7 |
| multiline | 40 | 0 | 0.0000 | 0.0000 | 7,294.0 | 7,909.5 |
| low_contrast | 40 | 0 | 0.0000 | 0.0000 | 6,171.5 | 7,060.35 |
| blur | 40 | 0 | 0.0000 | 0.0000 | 6,763.0 | 7,344.9 |
| skew | 40 | 0 | 0.0000 | 0.0000 | 6,175.0 | 7,157.25 |
| **Toàn bộ** | **200** | **0 (0%)** | **0.0000** | **0.0000** | **6,476.5** | **7,623.1** |

Theo split: dev 160 ảnh có median 6,398.5 ms, p95 7,633.55 ms; test 40 ảnh có median 6,626.0 ms, p95 7,516.5 ms. Tổng 5,649 ký tự raw/normalized, 500 detections; tổng inference 1,244,806 ms (20.75 phút). Confidence trung bình 0.999175, nhỏ nhất 0.967010.

## Diễn giải và giới hạn

CER 0 là kết quả thật trên tập synthetic dùng đúng một font mở, nền/layout được kiểm soát và biến đổi nhẹ. Nó cho thấy pipeline/contract/model xử lý tốt tập đóng này, nhưng cũng là dấu hiệu **ceiling effect**; không chứng minh CER 0 trên ảnh camera, biển hiệu, tài liệu thật, chữ viết tay hoặc font khác. Chưa có ảnh camera được cấp quyền trong dataset v1, nên không được dùng số này để quảng bá chất lượng ngoài phạm vi.

Nhóm multiline chậm nhất theo median/p95. HL-09-06 chỉ được chọn preprocessing trên dev; test split giữ nguyên. Phase 11 cần bổ sung tập camera có quyền dùng trước khi kết luận khả năng tổng quát thực tế.

## Artifact và tái lập

- Raw predictions SHA-256: `2c90ef60384fc7527e88589de5d42a0651201f848270629df108dfb94c5644a4`.
- Results CSV SHA-256: `05d24d2421d6494d827d5723eb21f9713c65e9b54c3f0f4f3e8fdecfdad79abf`.
- Summary JSON SHA-256: `73f3216243c0385e91f1206d85d21fd429bfb7da9a5458b0c74bcd199fefc230`.
- Chạy evaluator lặp lại cho hai artifact metrics cùng hash.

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
