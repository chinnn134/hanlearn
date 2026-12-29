# HanLearn AI

**HanLearn AI** là ứng dụng hỗ trợ học tiếng Trung trên Web và Android, được xây dựng bằng Flutter, Backend Python/FastAPI, Firebase và các dịch vụ AI/OCR.

- **Website:** https://hanlearn-7553f.web.app/#/login
- **GitHub:** https://github.com/chinnn134/hanlearn

## 1. Tính năng

- Đăng ký, đăng nhập, đăng xuất và quản lý hồ sơ cá nhân.
- Tra cứu từ tiếng Trung bằng chữ Hán hoặc Pinyin; xem Pinyin, nghĩa tiếng Việt và thông tin HSK khi có.
- Lưu/bỏ lưu từ vựng và đồng bộ dữ liệu học tập theo tài khoản.
- Học bằng Flashcard, Quiz, ôn tập theo lịch và luyện tập HSK.
- Theo dõi tiến độ học tập trên Dashboard.
- Nhận dạng chữ Hán từ hình ảnh bằng PaddleOCR.
- Nhận giải thích từ vựng bằng Gemini AI.

## 2. Công nghệ sử dụng

| Thành phần | Công nghệ |
|---|---|
| Frontend | Flutter, Dart |
| Backend | Python, FastAPI, Pydantic |
| Xác thực | Firebase Authentication |
| Dữ liệu người dùng | Cloud Firestore |
| Dữ liệu từ điển | SQLite (12.000 mục theo báo cáo Phase 11) |
| AI | Gemini API |
| OCR | PaddleOCR, PP-OCRv6 |
| Kiểm thử | Flutter Test, pytest, Ruff |

## 3. Hướng dẫn kiểm tra ứng dụng

Để kiểm tra ứng dụng HanLearn AI:

1. **Trên nền tảng Web:**
   - Truy cập [HanLearn AI](https://hanlearn-7553f.web.app/#/login) bằng trình duyệt.
   - Đăng ký tài khoản hoặc đăng nhập để trải nghiệm các chức năng được hỗ trợ.

2. **Trên nền tảng Android:**
   - Tạo file APK theo hướng dẫn tại mục 6.
   - Cài đặt APK trên điện thoại hoặc trình giả lập Android.

3. **Chạy ứng dụng từ mã nguồn:**
   - Thực hiện cài đặt và khởi động Backend Python/FastAPI.
   - Khởi động ứng dụng Flutter Web hoặc Flutter Android theo hướng dẫn bên dưới.

> **Lưu ý:** Phiên bản Web được triển khai trên Firebase Hosting cung cấp giao diện truy cập trực tuyến. Các chức năng tra cứu từ điển qua API, nhận dạng văn bản bằng PaddleOCR và giải thích từ bằng Gemini cần kết nối với Backend Python/FastAPI và cấu hình dịch vụ tương ứng. Để kiểm tra đầy đủ các chức năng tích hợp, thực hiện theo hướng dẫn chạy ứng dụng cục bộ trong tài liệu này.

## 4. Yêu cầu môi trường

- Git.
- Python 3.13.
- Flutter 3.47.9 (bao gồm Dart).
- Google Chrome để chạy Web.
- Android SDK và Java toolchain nếu chạy Android.

Kiểm tra môi trường:

```powershell
git --version
python --version
flutter --version
flutter doctor
flutter devices
```

## 5. Backend Setup

Mở PowerShell tại thư mục gốc dự án (thư mục chứa `backend`, `apps` và `README.md`). Tạo môi trường Python và cài dependency Backend cơ bản:

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r backend\requirements.lock
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
```

Mở `.env` và cấu hình theo môi trường chạy. Không ghi API Key hoặc mật khẩu vào README/GitHub. Nếu chỉ chạy Backend cơ bản, đặt `OCR_PROVIDER=disabled` và `AI_PROVIDER=disabled` khi chưa cài hoặc cấu hình hai dịch vụ này.

Khởi động Backend:

```powershell
.\.venv\Scripts\python.exe -m uvicorn backend.app.main:app --host 127.0.0.1 --port 8000 --reload
```

### Environment Variables

Các biến chính cần xem trong `.env.example` và `docs/integrations/service-configuration.md`:

- Firebase: `APP_ENV`, `FIREBASE_PROJECT_ID`, `ALLOWED_ORIGINS`.
- OCR: `OCR_PROVIDER`, `OCR_DEVICE`, `OCR_MODEL_CACHE_DIR`, `OCR_ENABLE_MKLDNN`, `OCR_TIMEOUT_SECONDS`.
- OCR từ xa (nếu sử dụng): `OCR_SERVICE_URL`, `OCR_SERVICE_API_KEY`.
- Gemini: `AI_PROVIDER`, `AI_API_BASE_URL`, `AI_API_KEY`, `AI_MODEL`, `AI_TIMEOUT_SECONDS`.

Chỉ lưu secret trong `.env` local hoặc Secret Manager. Không đưa `AI_API_KEY`, `OCR_SERVICE_API_KEY` hay mật khẩu thật vào Flutter hoặc repository.

### Bật PaddleOCR thật

PaddleOCR dùng môi trường riêng. Tại thư mục gốc repository:

```powershell
python -m venv .venv-ocr
.\.venv-ocr\Scripts\python.exe -m pip install -r backend\requirements-ocr.lock
```

Cấu hình `OCR_PROVIDER=paddleocr` và giữ `OCR_ENABLE_MKLDNN=false` trên Windows CPU. Khởi động Backend bằng môi trường OCR:

```powershell
.\.venv-ocr\Scripts\python.exe -m uvicorn backend.app.main:app --host 127.0.0.1 --port 8000 --reload
```

### Bật Gemini AI

Cấu hình `AI_PROVIDER=gemini-openai`, `AI_API_BASE_URL`, `AI_API_KEY` và `AI_MODEL` trong `.env`. API Key chỉ được sử dụng ở Backend. Model được ghi nhận trong tài liệu Phase 10 là `gemini-3.5-flash-lite`; kiểm tra cấu hình hiện tại trước buổi demo.

## 6. Frontend Setup – Flutter

Tại PowerShell mới, từ thư mục gốc repository:

```powershell
Set-Location apps\flutter_app
flutter pub get --enforce-lockfile
```

### Chạy Web

Đảm bảo Backend đang chạy, sau đó thực hiện:

```powershell
flutter run -d chrome --web-port=3000 --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Mở http://localhost:3000.

### Chạy Android

Khởi động Android Emulator hoặc kết nối thiết bị. Kiểm tra ID bằng `flutter devices`, sau đó thay `emulator-5554` bằng ID thiết bị thực tế:

```powershell
flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

Android Emulator dùng `10.0.2.2` để truy cập Backend trên máy tính.

### Build APK

```powershell
flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

File APK được tạo tại `build\app\outputs\flutter-apk\app-debug.apk` (tính từ thư mục `apps\flutter_app`). Đây là APK debug để kiểm thử.

## 7. Database

- **SQLite:** `backend/data/dictionary/hanlearn_dictionary.sqlite3` – cơ sở dữ liệu từ điển.
- **Cloud Firestore:** lưu hồ sơ và dữ liệu học tập theo UID Firebase.
- **Firestore Rules:** `firebase/firestore.rules`.

Cấu trúc dữ liệu Firestore được mô tả tại `docs/architecture/firestore-data-model.md`. File SQLite không chứa tài khoản hoặc toàn bộ dữ liệu cá nhân trên Firestore.

## 8. API Documentation

Khi Backend đang chạy, mở tài liệu API tự sinh bởi FastAPI:

- **Swagger UI:** http://127.0.0.1:8000/docs
- **Health check:** http://127.0.0.1:8000/health

Endpoint `/health` chỉ xác nhận Backend đang chạy, không đảm bảo Firebase, OCR hoặc Gemini đã sẵn sàng.

## 9. Testing Instructions

Tại thư mục gốc repository, chạy kiểm thử Backend:

```powershell
.\.venv\Scripts\python.exe -m pytest backend\tests -q
```

Tại thư mục `apps\flutter_app`, chạy kiểm tra Flutter:

```powershell
flutter analyze
flutter test
```

## 10. User Manual

1. Mở website hoặc ứng dụng Android.
2. Đăng ký tài khoản hoặc đăng nhập bằng tài khoản demo do nhóm cung cấp.
3. Tra cứu từ tiếng Trung, xem thông tin và lưu từ cần học.
4. Sử dụng Flashcard, Quiz, luyện tập HSK và chức năng ôn tập.
5. Sử dụng quét ảnh và giải thích Gemini khi Backend cùng các provider tương ứng đã được cấu hình.


## Tài liệu liên quan

- Cấu hình Backend/OCR/AI: `docs/integrations/service-configuration.md`.
- Kiến trúc hệ thống: `docs/architecture/system-architecture.md`.
- Hướng dẫn demo Web local: `docs/demo/web-local-acceptance.md`.
## Video Demo

Xem video giới thiệu và trình diễn các chức năng của ứng dụng HanLearn AI:

[Video Demo HanLearn AI](https://drive.google.com/file/d/13BZSPhhF6mXx1vN_es1GHCQHDrAuQLLI/view?usp=sharing)
