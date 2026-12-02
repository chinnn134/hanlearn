# Phase 08 Android APK smoke — HL-08-02

Ngày chạy: 2026-11-22 (Asia/Saigon)

## Artifact và môi trường

- Branch `phase/08`, Flutter 3.47.9 / Dart 3.13.7.
- AVD `HanLearn_API35_D`, Android 15/API 35 x86_64, 1080 × 2400.
- Package `com.hanlearn.app`; versionName `1.0.0`, versionCode `1`.
- Debug APK local-demo: `apps/flutter_app/build/app/outputs/flutter-apk/app-debug.apk`.
- Kích thước: 222,536,911 bytes.
- SHA-256: `90EB5112DCC33BD983F4932F6DA834B1CB5B9C3C1AF909D55D66B7496AF39E02`.
- Build defines: Firebase Emulator và `API_BASE_URL=http://10.0.2.2:8000`.

## Clean-install smoke

1. Bật lại network của AVD sau airplane-mode test.
2. Gỡ đúng package test `com.hanlearn.app`, xóa app-local state test; dữ liệu Firestore Emulator không bị xóa.
3. Cài APK mới: `adb install` trả `Success`.
4. Mở launcher: process `com.hanlearn.app` hoạt động, Login render đúng.
5. Đăng nhập tài khoản Auth Emulator sau clean install.
6. Saved Words tải lại đúng `朋友` và `学习` từ Firestore Emulator, chứng minh không phụ thuộc app-local state.
7. Tra `xue`: FastAPI trả danh sách có `学习  xué xí`; kết nối backend `10.0.2.2:8000` hoạt động.

Kết quả: **PASS**.

## Lệnh tái lập

```powershell
cd apps/flutter_app
flutter build apk --debug `
  --dart-define=USE_FIREBASE_EMULATOR=true `
  --dart-define=API_BASE_URL=http://10.0.2.2:8000

adb uninstall com.hanlearn.app
adb install build/app/outputs/flutter-apk/app-debug.apk
adb shell monkey -p com.hanlearn.app -c android.intent.category.LAUNCHER 1
```

## Ranh giới artifact

APK này dành cho **local core demo**: source set debug mới cho phép HTTP đến Emulator;
main/release không nới cleartext. Không phân phối APK debug này như bản production.
HL-08-03 phải chốt demo local hoặc hosting HTTPS/CORS/secrets; muốn release APK gọi
backend public thì phải có HTTPS endpoint. OCR/AI thật vẫn `NOT VERIFIED — chưa tích hợp`.

