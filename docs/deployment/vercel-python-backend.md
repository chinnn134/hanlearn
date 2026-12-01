# Demo HanLearn: FastAPI trên Vercel, PaddleOCR trên máy local

Nếu code đã được push lên `phase/11`, làm theo [checklist deploy từng bước](huong-dan-deploy-vercel-ocr-local.md).

Hướng dẫn này khớp với code HanLearn ở checkout hiện tại. Flutter chỉ gọi Vercel. FastAPI trên Vercel xác minh Firebase ID token và chuyển riêng yêu cầu OCR qua HTTPS tới worker PaddleOCR trên máy cá nhân. Máy cá nhân và ngrok phải chạy trong suốt buổi demo.

```text
Flutter ──Firebase token + ảnh──▶ Vercel FastAPI
                                 │ kiểm tra token và ảnh
                                 └──HTTPS + secret──▶ ngrok ──▶ OCR worker local
Flutter ◀──────── kết quả OCR ─── Vercel ◀────────────── PaddleOCR
```

Vercel không gọi được `localhost` hoặc IP LAN trên máy bạn. ngrok cấp URL HTTPS public trỏ về `127.0.0.1:8765`; worker yêu cầu secret riêng. Gói ngrok Free hiện có một dev domain ổn định qua lần khởi động lại và hạn mức 20.000 HTTP requests, 1 GB dữ liệu đi ra mỗi tháng. [ngrok CLI](https://ngrok.com/docs/gateway/endpoints/agent-cli-quickstart) · [Hạn mức Free](https://ngrok.com/docs/pricing-limits)

## 1. File đã chuẩn bị trong repository

- `app.py` ở gốc export FastAPI app cho Vercel. Vercel Root Directory phải là **gốc repository (`./`)**, vì import Python dùng `backend.app...` và SQLite được đọc tại `backend/data/dictionary/hanlearn_dictionary.sqlite3`.
- `requirements.txt` ở gốc khai báo dependency để Vercel nhận diện FastAPI; khi sửa `backend/requirements.txt`, đồng bộ cả hai file.
- `.python-version` chọn Python 3.13.
- `backend/app/services/remote_ocr.py` chuyển ảnh tới worker bằng HTTPS; `backend/app/ocr_worker.py` chỉ mở route `/internal/health` và `/internal/ocr/recognize`.
- `backend/app/core/config.py` nhận `OCR_PROVIDER=remote`. `paddleocr` chỉ dùng trên máy local; `disabled` dùng khi chưa có worker.
- Flutter giới hạn ảnh ở 4 MB, yêu cầu Image Picker giảm chiều ảnh còn tối đa 1920 px và đặt chất lượng 75 cho định dạng hỗ trợ. PNG lớn vẫn có thể cần đổi sang JPEG.

Vercel Functions mặc định chặn **request body lớn hơn 4.5 MB**, tính cả multipart. API giới hạn phần ảnh ở 4.000.000 byte để chừa chỗ cho multipart. [Vercel Functions limits](https://vercel.com/docs/functions/limitations)

## 2. Kiểm tra code cục bộ

Trong PowerShell ở **thư mục gốc của checkout chứa các file trên**:

```powershell
python --version
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r backend\requirements-dev.lock
.\.venv\Scripts\python.exe -m pytest backend\tests -q
```

Test OCR từ xa tại `backend/tests/test_remote_ocr.py` dùng worker giả, nên không tải model PaddleOCR. `git status --short` trước khi commit; không thêm `.env`, model cache hoặc khóa bí mật.

## 3. Tạo secret và chạy PaddleOCR worker trên máy local

Tạo và gán secret ngẫu nhiên một lần trong **cùng PowerShell dùng để chạy worker**:

```powershell
$env:OCR_SERVICE_API_KEY = (& python -c "import secrets; print(secrets.token_urlsafe(48))").Trim()
$env:OCR_SERVICE_API_KEY.Length
```

Số in ra phải ít nhất 32. Dùng `Write-Output $env:OCR_SERVICE_API_KEY` để xem và sao chép giá trị thật sang Vercel; giữ kín nó và lưu lại để tái sử dụng. Đừng gán nguyên chuỗi mẫu `<SECRET_DA_TAO>` hoặc tạo secret mới khi Vercel vẫn dùng secret cũ. Không đặt secret trong Flutter hay commit vào Git. Trên máy OCR, dùng môi trường Python riêng cài dependency model:

```powershell
python -m venv .venv-ocr
.\.venv-ocr\Scripts\python.exe -m pip install -r backend\requirements-ocr.lock
```

Trong **chính terminal đã gán secret**, đặt các biến còn lại rồi chạy worker:

```powershell
$env:APP_ENV='local'
$env:OCR_PROVIDER='paddleocr'
$env:OCR_TIMEOUT_SECONDS='90'
$env:OCR_ENABLE_MKLDNN='false'
.\.venv-ocr\Scripts\python.exe -m uvicorn backend.app.ocr_worker:create_worker `
  --factory --host 127.0.0.1 --port 8765 --workers 1
```

Lần đầu PaddleOCR có thể tải model vào `.cache/paddleocr`; chờ worker khởi động xong. Worker chỉ bind loopback, tắt OpenAPI docs, yêu cầu `X-OCR-Service-Key` dài ít nhất 32 ký tự, kiểm tra loại ảnh và giới hạn byte/pixel. Kiểm tra từ terminal khác:

```powershell
curl.exe -i http://127.0.0.1:8765/internal/health
$ocrKey = Read-Host 'Dán OCR secret đã tạo'
curl.exe -i -H "X-OCR-Service-Key: $ocrKey" `
  http://127.0.0.1:8765/internal/health
```

Lệnh đầu phải trả **403**; lệnh thứ hai trả **200** với `{"status":"ok"}`. Không dùng `backend.app.main:app` làm worker, vì app đó mở thêm các route public khác.

## 4. Mở HTTPS tunnel đến worker

Tạo tài khoản ngrok Free, cài [ngrok CLI](https://ngrok.com/docs/gateway/endpoints/agent-cli-quickstart) và cấu hình authtoken theo Dashboard. Trong terminal riêng:

```powershell
ngrok http 8765
```

Ghi URL HTTPS mà ngrok hiển thị, ví dụ `https://abc.ngrok-free.dev`. Để ngrok và worker tiếp tục chạy. Kiểm tra từ một mạng khác, hoặc từ cùng máy qua URL ngrok:

```powershell
$ocrKey = Read-Host 'Dán OCR secret đã tạo'
curl.exe -i -H "X-OCR-Service-Key: $ocrKey" `
  https://abc.ngrok-free.dev/internal/health
```

Phải nhận 200. Nếu ngrok trả trang HTML/chặn request, xem log ngrok trước khi cấu hình Vercel. URL ngrok là public; secret vẫn bắt buộc cho mọi route worker. Có thể dừng tunnel sau buổi demo.

## 5. Tạo project Vercel

1. Import repository Git trong [Vercel Dashboard](https://vercel.com/dashboard) bằng **Add New → Project**. Chọn đúng nhánh chứa code này. Chọn **Root Directory `./`**; Vercel nhận diện `app.py` và `requirements.txt` ở root. Không chọn `backend/`.
2. Trong **Settings → Environment Variables**, tạo các biến dưới đây cho Production. Nếu deploy Preview, đặt biến tương ứng cho Preview. Sau khi đổi biến, **redeploy** để deployment mới nhận giá trị. [Vercel environment variables](https://vercel.com/docs/environment-variables/managing-environment-variables)

| Biến | Giá trị |
| --- | --- |
| `APP_ENV` | `production` |
| `FIREBASE_PROJECT_ID` | Firebase project cấp ID token cho Flutter; README hiện ghi `hanlearn-7553f` |
| `ALLOWED_ORIGINS` | Origin HTTPS chính xác của Flutter Web, ví dụ `https://app.example.com`; Android không dùng CORS |
| `OCR_PROVIDER` | `remote` |
| `OCR_SERVICE_URL` | URL gốc HTTPS của ngrok, ví dụ `https://abc.ngrok-free.dev`, không thêm `/internal/...` |
| `OCR_SERVICE_API_KEY` | Cùng secret ở bước 3 |
| `OCR_TIMEOUT_SECONDS` | `100` (worker dùng `90`, Flutter chờ `125`) |
| `MAX_IMAGE_BYTES` | `4000000` |
| `AI_PROVIDER` | `disabled` ban đầu; cấu hình Gemini riêng sau |
| `FIREBASE_TOKEN_CLOCK_SKEW_SECONDS` | `0` |

`APP_ENV=production` bắt buộc `FIREBASE_PROJECT_ID` và `ALLOWED_ORIGINS` chứa origin HTTPS cụ thể. Nếu chỉ demo Android, vẫn phải khai báo một origin HTTPS cụ thể để app khởi động; cập nhật nó khi có Web production. Không đặt `FIREBASE_AUTH_EMULATOR_HOST` trên Vercel. Backend chỉ xác minh chữ ký Firebase token bằng khóa công khai, không cần service-account JSON cho việc này.

3. Deploy. Ghi URL dạng `https://<ten-du-an>.vercel.app`. Vercel không chạy `backend/Dockerfile` và không cài `backend/requirements-ocr.lock`; model PaddleOCR chỉ ở máy local. [FastAPI trên Vercel](https://vercel.com/docs/frameworks/backend/fastapi)

## 6. Kiểm tra API public sau deploy

```powershell
$apiUrl='https://<ten-du-an>.vercel.app'
curl.exe "$apiUrl/health"
curl.exe -i "$apiUrl/api/v1/dictionary/search?q=学习"
```

`/health` trả 200 `{"status":"ok"}`. Tra từ không có Firebase token trả 401. Đăng nhập bằng tài khoản test trên Flutter và thử tra từ có token hợp lệ; cần trả 200 để xác nhận SQLite đã nằm trong Function bundle. `/health` không chứng minh từ điển, AI hoặc OCR sẵn sàng.

Khi worker và ngrok đều đang chạy, dùng Flutter đã đăng nhập để chọn ảnh JPEG/PNG nhỏ và bấm Nhận dạng. Luồng thành công trả `text`, `detections`, `processing_time_ms`, `provider_version`, `request_id` như trước. Nếu máy OCR tắt hoặc ngrok đứt, endpoint OCR trả **503**; nếu xử lý quá lâu trả **504**. Từ điển và `/health` trên Vercel vẫn hoạt động.

## 7. Trỏ Flutter vào URL Vercel

Từ `apps/flutter_app`, dùng **URL gốc**, không thêm `/api/v1`:

```powershell
flutter pub get --enforce-lockfile
flutter run -d emulator-5554 `
  --dart-define=API_BASE_URL=https://<ten-du-an>.vercel.app
```

Thay ID thiết bị bằng kết quả `flutter devices`. Khi build APK/Web, truyền cùng `--dart-define`. Flutter chỉ biết URL Vercel; URL ngrok và `OCR_SERVICE_API_KEY` ở phía server. Flutter Web phải chạy trên origin HTTPS đã khai báo trong `ALLOWED_ORIGINS`. Web cục bộ `http://localhost:3000` không gọi được deployment production với cấu hình CORS hiện tại; dùng backend local để test Web local.

## 8. Lỗi thường gặp

| Hiện tượng | Kiểm tra |
| --- | --- |
| Vercel build lỗi import/không thấy FastAPI | Root Directory phải là `./`, có root `app.py`, `requirements.txt`, `.python-version`; xem Build Logs. |
| `/health` trả 500 | Kiểm tra biến `APP_ENV`, `FIREBASE_PROJECT_ID`, `ALLOWED_ORIGINS`, `OCR_SERVICE_URL` HTTPS và secret; xem Function Logs. |
| Worker không khởi động | Dùng venv cài `requirements-ocr.lock`; đặt `OCR_PROVIDER=paddleocr`, secret dài ≥32 ký tự; chờ tải model. |
| OCR 503 | Kiểm tra worker, ngrok, URL, secret và log từng chặng. |
| OCR 504 | Ảnh/model xử lý lâu hoặc máy local yếu; dùng ảnh nhỏ và bảo đảm timeout worker < Vercel < Flutter. |
| OCR 413 | Toàn bộ multipart vượt 4.5 MB; chọn ảnh nhỏ hơn/JPEG. |
| OCR 403 tại worker | `X-OCR-Service-Key` thiếu hoặc khác giữa Vercel và local. |
| Web báo CORS | Thêm đúng origin HTTPS của Web vào `ALLOWED_ORIGINS`, rồi redeploy. |

## 9. Giới hạn của phương án demo

Máy local phải bật, không ngủ, có Internet và chạy cả worker lẫn ngrok. Worker chỉ có một tiến trình và PaddleOCR có lock inference; nhiều người OCR cùng lúc sẽ phải chờ. Ảnh đi qua Vercel và ngrok trước khi tới máy cá nhân, nên chỉ dùng ảnh có quyền xử lý. Không log ảnh, Firebase token hoặc secret. Nếu secret lộ, đổi đồng thời ở Vercel và local. Khi cần OCR 24/7, chuyển worker sang máy luôn bật hoặc host đủ tài nguyên.

Vercel/ngrok có thể dùng miễn phí trong hạn mức hiện hành, nhưng Firebase/Gemini có quota hoặc điều kiện thanh toán riêng. Kiểm tra [giới hạn Vercel](https://vercel.com/docs/functions/limitations) và [giới hạn ngrok](https://ngrok.com/docs/pricing-limits) trước buổi demo.
