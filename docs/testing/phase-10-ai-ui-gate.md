# Phase 10 AI UI gate — HL-10-04

Ngày chạy: 2026-11-28 (Asia/Saigon). Trạng thái: **PASS**.

## Hành vi đã khóa

- Dictionary Detail luôn hiển thị nghĩa/Pinyin/nguồn đã xác minh độc lập với AI.
- Người dùng chủ động bấm `Tạo giải thích AI`; app không gọi AI nền.
- Card gắn nhãn `Nội dung do AI tạo`, nhắc nội dung chỉ tham khảo và hiển thị provider version.
- Client gửi `vocabId` và context tùy chọn tới backend, dùng Firebase ID token, refresh đúng một lần sau 401; không chứa Gemini key.
- Timeout/network/429/quota/503/response sai schema được map thành thông báo kiểm soát. Card cho thử lại và giữ nguyên dữ liệu từ điển.
- Widget test màn hẹp phát hiện overflow ban đầu; bố cục nhãn đã đổi sang responsive và test lại không còn overflow.

## Gate dùng chung Web và Android

- `flutter analyze`: PASS.
- `flutter test`: 44/44 PASS, gồm repository success/401/quota/schema và UI success/fallback.
- Web release build với `API_BASE_URL=http://localhost:8000`: PASS; `main.dart.js` 3.526.490 byte, SHA-256 `3E77597361835BB2189F2CF1DAFE79D8BE5E8754B12C8B7B34FE8009C15F98DC`.
- Android debug APK với `API_BASE_URL=http://10.0.2.2:8000`: PASS; 170.430.169 byte, SHA-256 `90D89E10C329BCA432B3DDCD84FAD629AC3DDAEF6998749628E871A05818C4D1`.
- APK cài thành công lên emulator Android API 35; launch đúng package `com.hanlearn.app/.MainActivity`, top-resumed và không có `FATAL EXCEPTION` liên quan package trong log kiểm tra.

Build artifact nằm trong thư mục ignored và không được commit. Provider/backend inference thật đã được kiểm riêng ở HL-10-02/03; gate này kiểm client contract, nhãn, fallback và hai target Flutter.
