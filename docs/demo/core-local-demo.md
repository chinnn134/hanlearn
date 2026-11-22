# HanLearn core — hướng dẫn demo local

Phiên bản: Phase 08 · 2026-11-22

Hướng dẫn này chạy bản **core**: Auth/Firestore, từ điển nhập tay, Saved Words,
Flashcard, Quiz/lịch ôn, Dashboard và Scanner preview/nhập tay. OCR/AI thật chưa
tích hợp; không dùng production credentials trong chế độ Emulator.

## 1. Chuẩn bị một lần

Từ thư mục gốc repo:

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r backend\requirements.lock
npm ci --prefix firebase
Set-Location apps\flutter_app
flutter pub get --enforce-lockfile
Set-Location ..\..
```

Yêu cầu: Python 3.13, Flutter 3.47.9, Firebase CLI, Chrome; Android SDK/Java nếu
demo Android. Không commit `.env`, tài khoản demo, token hoặc key.

## 2. Khởi động bốn tiến trình local

### Terminal A — Firebase cô lập

```powershell
firebase emulators:start --only 'auth,firestore' --project demo-hanlearn
```

Auth chạy `127.0.0.1:9099`, Firestore `127.0.0.1:8080`. Dữ liệu ở tiến trình
Emulator, không phải project `hanlearn-7553f`.

### Terminal B — backend Python

```powershell
$env:APP_ENV='local'
$env:FIREBASE_PROJECT_ID='demo-hanlearn'
$env:FIREBASE_AUTH_EMULATOR_HOST='127.0.0.1:9099'
$env:ALLOWED_ORIGINS='http://localhost:3000'
.\.venv\Scripts\python.exe -m uvicorn backend.app.main:app `
  --host 127.0.0.1 --port 8000
```

Kiểm tra `curl.exe http://127.0.0.1:8000/health`; phải trả `{"status":"ok"}`.

### Terminal C — Flutter Web

```powershell
Set-Location apps\flutter_app
flutter run -d chrome --web-port=3000 `
  --dart-define=USE_FIREBASE_EMULATOR=true `
  --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Mở `http://localhost:3000`, tạo một tài khoản test bằng UI rồi đăng nhập. Footer
đỏ phải báo đang chạy Emulator. Không nhập production credentials.

### Terminal D — Flutter Android Emulator

```powershell
Set-Location apps\flutter_app
flutter run -d emulator-5554 `
  --dart-define=USE_FIREBASE_EMULATOR=true `
  --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

Thay device ID theo `flutter devices`. `10.0.2.2` là host loopback nhìn từ Android
Emulator. Đăng nhập cùng tài khoản test của Web để quan sát đồng bộ.

## 3. Kịch bản demo core

1. Web tạo tài khoản/đăng nhập; Android đăng nhập cùng tài khoản.
2. Tra `xue` hoặc nhập `学习`; mở mục từ có nguồn OpenCidian, lưu từ.
3. Mở Saved Words trên target còn lại và xác nhận đồng bộ.
4. Học Flashcard, hoàn thành Quiz, mở Today Review.
5. Dashboard kiểm số từ lưu/đã học/đến hạn và Quiz gần đây.
6. Mở Scanner: chọn/chụp ảnh để preview hoặc nhập chữ thủ công; xác nhận nhãn
   “OCR chưa được cấu hình”, không gọi kết quả nhập tay là OCR.
7. Logout/login và xác nhận dữ liệu còn tồn tại.

## 4. Bảng URL theo target

| Target | `API_BASE_URL` | Firebase |
|---|---|---|
| Web local | `http://127.0.0.1:8000` | Emulator `localhost` khi `USE_FIREBASE_EMULATOR=true` |
| Android Emulator | `http://10.0.2.2:8000` | Emulator `10.0.2.2` khi define bật |
| Android thiết bị thật, debug LAN | `http://<LAN-IP-host>:8000` | bỏ define để dùng Firebase project thật; backend bind `0.0.0.0` và verify project thật |
| Web/Android public | `https://api.example.com` | Firebase project thật; backend staging/production |

Flutter hiện cố định Firebase Emulator Android ở `10.0.2.2`, nên thiết bị thật
không dùng được Auth/Firestore Emulator chỉ bằng đổi API URL. Với thiết bị thật,
chọn Firebase project thật + backend LAN debug, hoặc triển khai backend HTTPS.
Không mở firewall/bind `0.0.0.0` ngoài mạng tin cậy.

## 5. Điều kiện nếu triển khai public

- Backend bắt buộc `APP_ENV=staging|production`, `FIREBASE_PROJECT_ID` thật và
  `ALLOWED_ORIGINS` là danh sách origin HTTPS cụ thể; Settings từ chối wildcard,
  origin HTTP và Auth Emulator ngoài local.
- Dùng reverse proxy/hosting HTTPS, đồng bộ clock, giới hạn request/body và secret
  store. Không đặt service account, OCR key hoặc AI key trong Flutter/Git/log.
- Release Android không cho cleartext; `API_BASE_URL` phải HTTPS. Cấu hình HTTP
  Emulator và user CA chỉ tồn tại trong source set debug.
- `/health` chỉ chứng minh process API sống, không chứng minh Firebase/OCR/AI sẵn sàng.
- Core hiện chưa chọn hosting public. Phase 08 bàn giao demo local tái lập; không
  tự ý deploy, mở firewall hoặc tạo chi phí cloud.

## 6. Dừng demo

Dừng từng tiến trình bằng `Ctrl+C`. Dữ liệu Emulator là dữ liệu test tạm; không
coi đó là backup. Không push commit/branch nếu người dùng chưa yêu cầu.

