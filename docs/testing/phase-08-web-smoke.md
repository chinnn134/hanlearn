# Phase 08 Web release smoke — HL-08-01

Ngày chạy: 2026-11-22 (Asia/Saigon)

## Artifact và môi trường

- Branch `phase/08`, Flutter 3.47.9 / Dart 3.13.7.
- `flutter build web --release` với Firebase Emulator và
  `API_BASE_URL=http://127.0.0.1:8000`: **PASS**.
- Artifact: `apps/flutter_app/build/web` (không commit build output).
- HTTP server local: `http://127.0.0.1:3002`.
- Chrome 157, profile test sạch riêng tại `D:\Temp\hanlearn-phase08-chrome`.
- FastAPI local `127.0.0.1:8000`; Auth/Firestore Emulator `9099/8080`.

## Smoke checks

| Kiểm tra | Kết quả |
|---|---|
| Chrome profile sạch tải Web release | PASS; màn Đăng nhập render đúng ở 1440 × 1000 |
| Nhãn môi trường emulator | PASS; cảnh báo không dùng production credentials hiển thị |
| `GET /` | 200; 1,556 bytes |
| `GET /main.dart.js` | 200; 3,512,468 bytes |
| `GET /health` backend | 200, `status=ok` |
| CORS preflight từ `http://127.0.0.1:3002` | PASS; đúng allow-origin cấu hình |
| Full authenticated Web core | PASS kế thừa HL-07-03 trên cùng release config/backend/emulator |

Screenshot smoke được tạo ngoài repo tại `D:\Temp\hanlearn-phase08-web.png` để
không đưa artifact nhị phân tạm vào Git. Màn hình cho thấy layout đăng nhập đầy đủ,
không trắng trang hoặc lỗi bootstrap.

## Lệnh tái lập

```powershell
cd apps/flutter_app
flutter build web --release `
  --dart-define=USE_FIREBASE_EMULATOR=true `
  --dart-define=API_BASE_URL=http://127.0.0.1:8000

# Phục vụ build/web trên 127.0.0.1:3002, sau đó mở Chrome profile sạch.
```

## Giới hạn

Đây là bản **core local demo**, chưa phải hosting public. OCR/AI thật vẫn
`NOT VERIFIED — chưa tích hợp`. Phase 08 còn Android APK smoke, hướng dẫn backend
demo và changelog/giới hạn core; không tag `v1.0.0-mvp`.

