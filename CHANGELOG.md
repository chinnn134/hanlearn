# Changelog

Mọi thay đổi đáng chú ý của HanLearn được ghi tại đây. Dự án chưa phát hành tag công khai.

## Unreleased — Phase 11 upgrades

- Mở rộng corpus OpenCidian backend từ 500 lên 12.000 mục: 11.773 mục có HSK và 227 mục có nghĩa Việt hợp lệ nhưng không có HSK.
- HSK trở thành metadata tùy chọn (`levels={}` khi thiếu); SQLite/manifest/checksum/report được tái tạo từ nguồn pin.

## [0.8.0-core] - 2026-11-22

### Có trong bản core

- Một codebase Flutter chạy trên Web và Android, dùng backend Python/FastAPI.
- Firebase Email/Password, hồ sơ theo UID, Firestore Rules và đồng bộ dữ liệu cá nhân.
- Tra từ Hanzi/Pinyin từ corpus 500 mục có nguồn, lưu/bỏ lưu từ.
- Flashcard, Quiz, lịch ôn, Dashboard, Profile/Settings và trạng thái offline/error.
- Chọn/chụp và preview ảnh; người dùng nhập hoặc dán chữ Hán thủ công để tiếp tục tra cứu.
- Local demo tái lập với Firebase Auth/Firestore Emulator, Web release bundle và Android debug APK.

### Giới hạn có chủ ý

- OCR thật chưa tích hợp. Ảnh không được gửi đi và văn bản nhập tay không được gọi là kết quả OCR.
- AI thật chưa tích hợp. Backend chưa dùng API key/provider/model; adapter mặc định trả `503 SERVICE_NOT_CONFIGURED`.
- Bản bàn giao dùng local demo, chưa deploy Web/backend public và Android artifact là debug-only.
- Chrome platform test runner còn treo ở `loading`; live Chromium smoke/E2E đã pass và giới hạn này được ghi trong báo cáo.
- Đây không phải MVP hoàn chỉnh. Không tạo tag `v1.0.0-mvp`; tag đó chỉ được phép sau Phase 09–11.

### Phiên bản artifact

- Nhãn bàn giao: `0.8.0-core`.
- Flutter/Android version: `0.8.0+8` (`versionName=0.8.0`, `versionCode=8`).
- Hướng dẫn demo: `docs/demo/core-local-demo.md`.
- Bằng chứng: `docs/release/core-release-notes.md` và `docs/testing/test-report-core.md`.
