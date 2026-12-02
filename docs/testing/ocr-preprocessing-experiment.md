# Thử nghiệm OpenCV preprocessing — HL-09-06

Ngày chạy: 2026-11-23 (Asia/Saigon).

## Quyết định trước thử nghiệm

- Chỉ dùng 160 ảnh `dev`; không chạy hoặc nhìn `test` để chọn biến thể.
- So sánh ảnh gốc với `opencv-gray-clahe-v1`: OpenCV 4.10.0, decode BGR → grayscale → CLAHE `clipLimit=2.0`, tile `8×8` → PNG.
- Giữ nguyên PaddleOCR/model/CPU/thread/timeout và evaluator `nfc-whitespace-v1` của baseline.
- Ưu tiên không tăng CER/failure; sau đó mới xem latency. Baseline synthetic đã CER 0 nên không thể chứng minh cải thiện độ chính xác trên tập này.

## Kết quả dev thật

| Nhóm | CER gốc | CER CLAHE | Median gốc ms | Median CLAHE ms | Δ median | P95 gốc ms | P95 CLAHE ms | Δ p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| clear | 0 | 0 | 5.835,5 | 3.538,0 | -39,37% | 6.600,25 | 3.988,45 | -39,57% |
| multiline | 0 | 0 | 7.294,0 | 4.605,0 | -36,87% | 7.913,5 | 7.104,95 | -10,22% |
| low_contrast | 0 | 0 | 6.061,0 | 3.966,0 | -34,57% | 6.903,7 | 4.555,55 | -34,01% |
| blur | 0 | 0 | 6.763,0 | 3.986,0 | -41,06% | 7.222,5 | 4.310,55 | -40,32% |
| skew | 0 | 0 | 4.563,0 | 3.989,0 | -12,58% | 7.134,0 | 4.301,6 | -39,70% |
| **Toàn dev** | **0** | **0** | **6.398,5** | **3.990,0** | **-37,64%** | **7.633,55** | **5.183,85** | **-32,09%** |

Cả hai lượt có 160/160 success, 400 detections và failure 0%. Confidence trung bình đổi từ 0,999285 sang 0,999167; confidence nhỏ nhất từ 0,990894 sang 0,989214. Tổng inference giảm từ 980.479 ms xuống 652.583 ms.

`latency_ms` đo inference sau khi ảnh đã được tạo, giống contract provider. Benchmark preprocessing riêng 800 mẫu (160 ảnh × 5 lượt) có median 5,173 ms, p95 6,029 ms, max 7,761 ms; overhead nhỏ hơn nhiều so với chênh lệch inference nhưng không bị che khỏi báo cáo.

## Kết luận

CLAHE không làm giảm CER trên synthetic dev và giảm inference latency quan sát được. Tuy nhiên tập này chỉ có một font/layout được kiểm soát và đã ceiling CER 0; chưa có bằng chứng trên ảnh camera, nền phức tạp, màu chữ hữu ích hoặc tài liệu thật. Vì vậy **không bật preprocessing mặc định trong service production ở Phase 09**. Giữ `none` là mặc định; `gray-clahe` chỉ là biến thể thí nghiệm để kiểm lại trên dataset camera có quyền dùng ở Phase 11. Test split vẫn nguyên vẹn và chưa được dùng cho lựa chọn này.

## Artifact và tái lập

- Raw CLAHE SHA-256: `8261fccee619ce9c689bdb4b40a07fe3980698ea97403d8206f197d5d22fb1de`.
- Metrics CLAHE: results `64470399e5150cad00c0daa149f5f6be2a47b26ab7449062d7ddf44b656d6d93`; summary `53c9e5ca30a85bd49e70c6a7f3eb5d98ebbbb45c31d28d4952b54788179de67c`.
- 160 source hashes và 160 inference hashes đều duy nhất; không hash nào giống nhau giữa source và ảnh đã xử lý.

```powershell
.venv-ocr\Scripts\python.exe ai\experiments\run_baseline.py `
  --cache-dir D:\ModelCache\HanLearn\PaddleX `
  --output ai\evaluation\runs\preprocess-gray-clahe-v1\raw_predictions.jsonl `
  --metadata ai\evaluation\runs\preprocess-gray-clahe-v1\run_metadata.json `
  --split dev --preprocess gray-clahe --resume

.venv-ocr\Scripts\python.exe ai\evaluation\evaluate_cer.py `
  --predictions ai\evaluation\runs\preprocess-gray-clahe-v1\raw_predictions.jsonl `
  --output ai\evaluation\runs\preprocess-gray-clahe-v1\metrics --split dev

.venv-ocr\Scripts\python.exe ai\experiments\benchmark_preprocessing.py `
  --split dev --repetitions 5 `
  --output ai\evaluation\runs\preprocess-gray-clahe-v1\preprocessing_benchmark.json
```
