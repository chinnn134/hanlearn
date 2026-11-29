# HanLearn AI — mở và nghiệm thu Web local trước Hosting

Ngày cập nhật: 2026-11-29 · Issue `HL-10-07`

Tài liệu này dành cho người nghiệm thu chạy HanLearn AI trên máy Windows trước
khi đưa Flutter Web lên Firebase Hosting. Quy trình dùng:

- Flutter Web tại `http://localhost:3000`;
- backend Python/FastAPI tại `http://127.0.0.1:8000`;
- Firebase project thật `hanlearn-7553f` cho đăng nhập và dữ liệu;
- PaddleOCR chạy trong backend;
- Gemini chạy qua API key chỉ lưu ở backend.

Đây là nghiệm thu local trước deploy, không phải bản public. Không chạy Firebase
Auth/Firestore Emulator trong quy trình này và không truyền
`USE_FIREBASE_EMULATOR=true` cho Flutter.

## 1. Điều kiện chuẩn bị

Cần có:

- kết nối Internet;
- Chrome;
- Flutter 3.47.9 và Python 3.13;
- file `.env` ở thư mục gốc đã có Project ID, cấu hình OCR và Gemini;
- môi trường Python `.venv-ocr` đã cài `backend/requirements-ocr.lock`;
- Firebase Authentication Email/Password đã bật trong project
  `hanlearn-7553f`.

Mở PowerShell tại thư mục dự án:

```powershell
Set-Location D:\HOCTAP\DACN\HANLEARN
flutter --version
python --version
```

Nếu chưa có môi trường OCR, chỉ cần tạo một lần:

```powershell
python -m venv .venv-ocr
.\.venv-ocr\Scripts\python.exe -m pip install -r backend\requirements-ocr.lock
```

Không đưa `.env`, Gemini API key, token Firebase hoặc model cache vào Git.

## 2. Kiểm tra cấu hình `.env`

Mở `D:\HOCTAP\DACN\HANLEARN\.env` và kiểm tra các giá trị quan trọng. Không
sao chép API key vào tài liệu hoặc ảnh chụp màn hình.

```dotenv
APP_ENV=local
FIREBASE_PROJECT_ID=hanlearn-7553f
FIREBASE_AUTH_EMULATOR_HOST=
ALLOWED_ORIGINS=http://localhost:3000

OCR_PROVIDER=paddleocr
OCR_DEVICE=cpu
OCR_VERSION=PP-OCRv6
OCR_DETECTION_MODEL=PP-OCRv6_medium_det
OCR_RECOGNITION_MODEL=PP-OCRv6_medium_rec
OCR_ENABLE_MKLDNN=false

AI_PROVIDER=gemini-openai
AI_API_BASE_URL=<endpoint Gemini OpenAI-compatible đã cấu hình>
AI_API_KEY=<API key thật, không chia sẻ>
AI_MODEL=gemini-3.5-flash-lite
```

Lưu ý:

- `FIREBASE_AUTH_EMULATOR_HOST` phải để trống để dùng Firebase thật.
- `ALLOWED_ORIGINS` phải có đúng `http://localhost:3000`.
- `OCR_ENABLE_MKLDNN` phải giữ `false` trên Windows CPU hiện tại.
- Không đặt `AI_API_KEY` trong lệnh `flutter run` hoặc mã Flutter.

## 3. Mở backend Python

Mở **PowerShell thứ nhất** tại thư mục gốc:

```powershell
Set-Location D:\HOCTAP\DACN\HANLEARN
.\.venv-ocr\Scripts\python.exe -m uvicorn backend.app.main:app `
  --host 127.0.0.1 `
  --port 8000
```

Lần chạy PaddleOCR đầu tiên có thể mất thêm thời gian để tải hoặc khởi tạo
model. Giữ cửa sổ PowerShell này mở trong suốt buổi nghiệm thu.

Mở **PowerShell thứ hai** để kiểm tra backend:

```powershell
curl.exe http://127.0.0.1:8000/health
```

Kết quả đúng:

```json
{"status":"ok"}
```

Có thể mở `http://127.0.0.1:8000/docs` để xem API. `/health` chỉ xác nhận tiến
trình backend đang chạy, chưa chứng minh OCR hoặc Gemini trả kết quả thành công.

## 4. Mở Flutter Web

Trong **PowerShell thứ hai**:

```powershell
Set-Location D:\HOCTAP\DACN\HANLEARN\apps\flutter_app
flutter pub get --enforce-lockfile
flutter run -d chrome --web-port=3000 `
  --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Không thêm `--dart-define=USE_FIREBASE_EMULATOR=true`.

Chrome thường tự mở. Nếu không, truy cập:

```text
http://localhost:3000
```

Khi Flutter báo `A Dart VM Service ...` và trang đăng nhập HanLearn AI xuất hiện,
Web đã sẵn sàng. Giữ cả hai PowerShell đang chạy.

## 5. Tạo tài khoản hoặc đăng nhập

1. Tại màn **Đăng nhập**, nhập email và mật khẩu.
2. Nếu chưa có tài khoản, chọn **Chưa có tài khoản? Tạo mới**.
3. Nhập email hợp lệ và mật khẩu ít nhất 6 ký tự.
4. Bấm **Tạo tài khoản**; ứng dụng tự chuyển tới Home.
5. Nếu đã có tài khoản, dùng **Đăng nhập**.

Không dùng mật khẩu quan trọng cho tài khoản nghiệm thu. Dữ liệu của tài khoản
này được lưu trong Firebase project thật và có thể thấy lại khi đăng nhập trên
Android bằng cùng email.

## 6. Điều hướng chính

Trên màn hình Web rộng, menu nằm bên trái:

- **Home**: Dashboard và các lối tắt;
- **Tra từ**: tìm Hanzi hoặc Pinyin;
- **Từ đã lưu**: danh sách từ của tài khoản;
- **Ôn tập**: các từ đến hạn hôm nay.

Góc trên bên phải có:

- biểu tượng **Scanner** để nhận dạng ảnh;
- biểu tượng **Hồ sơ** để sửa tên, mở Cài đặt hoặc đăng xuất.

## 7. Kịch bản nghiệm thu đề xuất

Thực hiện theo thứ tự dưới đây để dữ liệu của bước trước được dùng cho bước sau.

### 7.1. Home và Dashboard

1. Mở **Home**.
2. Kiểm tra các lối tắt Tra từ, Từ đã lưu, Ôn Flashcard, Làm Quiz, Ôn hôm nay
   và Scanner.
3. Kiểm tra ba chỉ số: **Từ đã lưu**, **Từ đã học**, **Đến hạn hôm nay**.
4. Khi có mạng, nhãn nên là **Đã đồng bộ từ máy chủ**.

Tài khoản mới có thể hiển thị số liệu bằng 0; đây là trạng thái bình thường.

### 7.2. Tra và lưu từ

1. Chọn **Tra từ**.
2. Thử lần lượt `学习`, `xuéxí` hoặc `xue xi`.
3. Chọn một kết quả để mở chi tiết.
4. Kiểm tra chữ giản thể/phồn thể, Pinyin, nghĩa Việt, nguồn và ghi công.
5. Bấm **Lưu từ**.
6. Lưu thêm ít nhất một từ có nghĩa khác để đủ dữ liệu tạo Quiz.
7. Mở **Từ đã lưu** và xác nhận các từ vừa lưu xuất hiện.

Nếu bấm **Bỏ lưu**, ứng dụng yêu cầu xác nhận. Lịch sử Quiz và lịch ôn đã ghi
không bị xóa theo từ.

### 7.3. Giải thích bằng AI

1. Mở chi tiết một từ trong **Tra từ**.
2. Bấm **Tạo giải thích AI**.
3. Chờ thẻ **Nội dung do AI tạo** xuất hiện.
4. Kiểm tra giải thích tiếng Việt, ví dụ và tên provider/model.

Nội dung AI chỉ để hỗ trợ học, không thay thế dữ liệu từ điển phía trên. Nếu gặp
quota, timeout hoặc output không hợp lệ, ứng dụng phải giữ nguyên nội dung từ
điển và cho phép thử lại có chủ đích.

### 7.4. Flashcard

1. Về **Home**, chọn **Ôn Flashcard**.
2. Chạm thẻ hoặc bấm **Lật thẻ** để xem Pinyin và nghĩa.
3. Dùng **Trước**/**Sau** để chuyển thẻ.
4. Đánh giá từng thẻ bằng **Chưa biết** hoặc **Đã biết**.
5. Hoàn thành toàn bộ lượt học và kiểm tra thông báo hoàn thành.

Đánh giá Flashcard tạo/cập nhật lịch ôn của tài khoản.

### 7.5. Quiz

1. Đảm bảo đã lưu ít nhất hai từ có nghĩa khác nhau.
2. Tại **Home**, chọn **Làm Quiz**.
3. Chọn một đáp án rồi bấm **Kiểm tra**, hoặc chọn **Bỏ qua**.
4. Xem đáp án và giải thích trước khi sang câu tiếp theo.
5. Hoàn thành Quiz và kiểm tra tổng số đúng, đã trả lời, bỏ qua.
6. Về Home và xác nhận kết quả xuất hiện trong **Quiz gần đây**.

### 7.6. Ôn hôm nay

1. Chọn **Ôn tập** hoặc lối tắt **Ôn hôm nay**.
2. Kiểm tra danh sách từ đến hạn.
3. Bấm **Ôn từ đến hạn** để mở Flashcard chỉ với các từ này.
4. Nếu không có từ đến hạn, ứng dụng phải hiển thị trạng thái hoàn thành hoặc
   hướng dẫn lưu từ mới.

### 7.7. Scanner và PaddleOCR

Chuẩn bị ảnh chữ Hán in rõ ở định dạng JPEG hoặc PNG, tối đa 8 MiB và 20 MP.

1. Chọn biểu tượng **Scanner**.
2. Bấm **Chọn ảnh từ máy** và chọn ảnh JPEG/PNG.
3. Kiểm tra preview, tên file, kích thước ảnh và dung lượng.
4. Bấm **Nhận dạng chữ**.
5. Chờ kết quả số vùng chữ và thời gian backend.
6. Kiểm tra, sửa lại nội dung trong **Văn bản cần xác nhận** nếu OCR sai.
7. Bấm **Tra văn bản đã xác nhận**.
8. Kiểm tra ứng dụng chuyển sang Tra từ với nội dung đã xác nhận.

WebP chỉ dùng để preview; nút nhận dạng bị khóa với WebP. Ảnh chỉ được gửi tới
backend khi bấm **Nhận dạng chữ** và không được lưu lâu dài mặc định.

### 7.8. Hồ sơ và đồng bộ dữ liệu

1. Chọn biểu tượng **Hồ sơ**.
2. Chọn **Sửa tên hiển thị**, nhập tên mới và lưu.
3. Mở **Cài đặt** để kiểm tra email, UID và trạng thái cấu hình.
4. Bấm **Đăng xuất**, sau đó đăng nhập lại cùng tài khoản.
5. Xác nhận tên, từ đã lưu, lịch ôn và kết quả Quiz vẫn còn.

## 8. Checklist chấp nhận trước khi Hosting

Đánh dấu từng mục sau khi kiểm tra:

- [ ] Web mở được tại `http://localhost:3000` và không có màn hình trắng.
- [ ] Đăng ký, đăng nhập và đăng xuất hoạt động.
- [ ] Tra từ bằng Hanzi và Pinyin hoạt động.
- [ ] Lưu/bỏ lưu từ hoạt động và đúng tài khoản.
- [ ] Flashcard ghi được đánh giá.
- [ ] Quiz hoàn thành và xuất hiện trên Dashboard.
- [ ] Ôn hôm nay hiển thị đúng trạng thái.
- [ ] JPEG/PNG được PaddleOCR nhận dạng và cho sửa trước khi tra.
- [ ] Gemini tạo thẻ có nhãn AI mà không ghi đè nghĩa từ điển.
- [ ] Reload trang và đăng nhập lại không làm mất dữ liệu Firebase.
- [ ] Không thấy API key, token hoặc stack trace nhạy cảm trên giao diện.
- [ ] Chrome DevTools không có lỗi CORS hoặc request API thất bại ngoài dự kiến.

Ghi lại ảnh chụp màn hình và lỗi phát hiện được, nhưng che email, UID, token và
API key trước khi chia sẻ.

## 9. Xử lý lỗi thường gặp

### Backend không mở được

Kiểm tra đúng Python của `.venv-ocr`, port 8000 và `.env`:

```powershell
Get-NetTCPConnection -LocalPort 8000 -ErrorAction SilentlyContinue
curl.exe http://127.0.0.1:8000/health
```

### Web báo lỗi CORS

Đảm bảo Web chạy đúng port 3000 và `.env` có:

```dotenv
ALLOWED_ORIGINS=http://localhost:3000
```

Sau khi sửa `.env`, dừng backend bằng `Ctrl+C` rồi mở lại.

### Đăng nhập được nhưng tra từ trả 401

- xác nhận `FIREBASE_PROJECT_ID=hanlearn-7553f`;
- xác nhận `FIREBASE_AUTH_EMULATOR_HOST` đang trống;
- đăng xuất rồi đăng nhập lại để lấy token mới;
- kiểm tra đồng hồ Windows đang đúng ngày giờ.

### OCR trả `SERVICE_NOT_CONFIGURED` hoặc `503`

Kiểm tra `OCR_PROVIDER=paddleocr` và dùng `.venv-ocr`. Lần đầu hãy chờ model
khởi tạo xong. Không bật `OCR_ENABLE_MKLDNN` trên cấu hình Windows CPU hiện tại.

### AI trả `SERVICE_NOT_CONFIGURED`, timeout hoặc quota

Kiểm tra `AI_PROVIDER`, endpoint, model và key trong `.env`. Không đưa key ra
Flutter. Nếu gặp quota, chờ thời gian được thông báo rồi thử lại; ứng dụng vẫn
phải giữ nội dung từ điển chuẩn.

### Chrome không tự mở

Chạy `flutter devices` để xác nhận Chrome khả dụng, sau đó tự mở
`http://localhost:3000`.

## 10. Dừng phiên nghiệm thu

1. Quay lại PowerShell chạy Flutter, nhấn `q` hoặc `Ctrl+C`.
2. Quay lại PowerShell chạy Uvicorn, nhấn `Ctrl+C`.
3. Không cần chạy `firebase deploy`; tài liệu này chỉ phục vụ nghiệm thu local.

Sau khi toàn bộ checklist đạt, mới build Web release với URL backend HTTPS công
khai và deploy thư mục `apps/flutter_app/build/web` lên Firebase Hosting.
