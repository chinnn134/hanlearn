# Phase 11 — báo cáo mở rộng corpus OpenCidian

Ngày kiểm tra: 2026-11-29 · Issue `HL-11-01`

## Phạm vi

- Giữ nguồn OpenCidian commit pin `17873f10941c11ae4e410c91efdcb51c04b23c01` và CC BY-SA 4.0.
- Tăng SQLite backend từ 500 lên 12.000 mục.
- Cho phép mục có Hanzi, Pinyin và nghĩa Việt hợp lệ dù thiếu HSK.
- Biểu diễn HSK thiếu bằng `levels={}`; không dùng AI suy đoán level/nghĩa.
- Tạo lại database, review manifest, source manifest và build report.

## Kết quả artifact

| Chỉ số | Kết quả |
|---|---:|
| Tổng mục từ | 12.000 |
| Có ít nhất một mapping HSK | 11.773 |
| Không có HSK, vẫn có nghĩa Việt hợp lệ | 227 |
| Kích thước SQLite | 8.003.584 byte |
| SHA-256 SQLite | `39199c2ea6a560ce185101bf1803e313df7361a372589782760406499525bd99` |
| SHA-256 review manifest | `afafe5dc573c4d93f341ab924fb73b9774c85555054d3af6e6dfe608ddcc360a` |
| SQLite `PRAGMA integrity_check` | `ok` |

Hai lần build độc lập từ cùng `entries.jsonl`, `meta.json`, limit và review manifest tạo cùng SHA-256 SQLite. `source-manifest.json`, `build-report.json`, metadata trong SQLite và review manifest đều đối chiếu đúng count/hash.

## Cổng kiểm tra

| Kiểm tra | Kết quả |
|---|---|
| OpenCidian `npm run build` | PASS — 125.397 entries nguồn |
| OpenCidian `npm run validate` | PASS — 0 error, 0 warning |
| OpenCidian `npm test` | PASS — 15/15 |
| Ruff backend | PASS |
| Builder tests trong `.venv` | PASS — 5/5 |
| Full backend trong `.venv-ocr` | PASS — 54/54 |
| `pip check` trong `.venv-ocr` | PASS |
| Flutter analyze | PASS |
| Flutter tests | PASS — 45/45 |

Môi trường `.venv` core cũ không collect được full suite vì thiếu dependency `truststore` đã thêm ở Phase 10; test builder độc lập vẫn pass trong môi trường này. Full backend suite chạy bằng `.venv-ocr`, là môi trường đầy đủ dùng cho backend OCR/AI hiện tại.

## Giới hạn chất lượng

Audit mở rộng kiểm tự động 12.000/12.000 mục về ID, schema, Hanzi/Pinyin, nghĩa Việt không rỗng, HSK nếu có, chính sách ví dụ và provenance. Kết quả: 12.000 accepted, 0 corrected, 0 rejected; 295 mục nhiều nghĩa, 209 mục có cờ variant/context và 38 mục có register/sense nhạy cảm.

Không có spot-check ngôn ngữ thủ công mới cho 11.500 mục bổ sung và không có review chuyên gia độc lập. Báo cáo này không khẳng định mọi nghĩa Việt tuyệt đối chính xác; ứng dụng phải tiếp tục hiển thị nguồn và không dùng AI làm canonical.
