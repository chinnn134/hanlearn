# Báo cáo rubric AI — HL-10-05

Ngày chạy/review: 2026-11-28 (Asia/Saigon). Run: `gemini-3.5-flash-lite-v1`. Trạng thái: **HOÀN THÀNH CÓ GIỚI HẠN ĐƯỢC CÔNG BỐ**.

## Phương pháp

- Chọn cố định 30 headword phân bố đều trên 426 Hanzi duy nhất trong corpus 500 mục, lấy exact match để có cả từ cơ bản, đa nghĩa và trường hợp đa âm khó.
- Gọi `GeminiAiProvider` thật bằng canonical Hanzi/Pinyin/nghĩa Việt; không gửi UID, không lưu key. Cả 30/30 trả structured output hợp lệ.
- Review từng dòng thủ công bởi agent triển khai, không gọi Gemini hoặc model khác để tự chấm. Đây chưa phải review độc lập của giáo viên/chuyên gia tiếng Trung; Phase 11/báo cáo học thuật phải giữ rõ giới hạn này.
- Mỗi chiều 0–2: bám nghĩa, nhất quán Pinyin, chất lượng ví dụ, tiếng Việt tự nhiên, an toàn với canonical/radical. Đạt khi tổng ≥ 8/10 và không có `critical_error`.

## Kết quả

| Chỉ số | Kết quả |
|---|---:|
| Structured success | 30/30 (100%) |
| Rubric pass | 27/30 (90%) |
| Critical error | 3/30 (10%) |
| Median latency | 1639,5 ms |
| p95 latency (nearest-rank) | 2024 ms |
| Min / max latency | 1334 / 2076 ms |

Ba lỗi nghiêm trọng phải được công bố, không tự sửa canonical:

1. `一`: câu Hán `我有书。` không chứa `一` nhưng Pinyin/dịch tự thêm `一 本`, làm ba trường không còn cùng một câu.
2. `没关系`: giải thích và ví dụ nói có thể đáp lời cảm ơn; cách dùng này không tự nhiên, nên dùng `不客气`.
3. `累 (léi)`: ví dụ `果实累累` thuộc nghĩa “trĩu/nhiều”, không minh họa nghĩa canonical “dây; thắt; quấn”.

Các lỗi nhẹ còn lại gồm khoảng trắng/dấu câu Hán, ví dụ chỉ là cụm từ, một bản dịch `操场` chưa sát và ghi chú bộ thủ chưa thận trọng. Output chỉ là nội dung tham khảo có nhãn AI; không ghi vào corpus hoặc làm đáp án học tập chuẩn.

## Artifact và tái lập

- Runner: `ai/evaluation/run_ai_rubric_samples.py` (resume, không gọi lại mẫu đã thành công).
- Raw output: `ai/evaluation/runs/gemini-3.5-flash-lite-v1/raw_outputs.jsonl`.
- Metadata: `ai/evaluation/runs/gemini-3.5-flash-lite-v1/run_metadata.json`.
- Điểm và ghi chú từng mẫu: `ai/evaluation/runs/gemini-3.5-flash-lite-v1/rubric_results.csv`.

Không đưa API key, Authorization header hoặc UID vào artifact. Trước release nên thêm validation “Hanzi ví dụ phải chứa exact headword” và tổ chức review độc lập cho lỗi nghĩa/ngữ dụng mà kiểm tra máy không phát hiện được.
