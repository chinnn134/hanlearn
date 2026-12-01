# Deploy HanLearn: Vercel + OCR trên máy local

Hướng dẫn thao tác sau khi code đã được push lên GitHub. Repository: [`chinnn134/hanlearn`](https://github.com/chinnn134/hanlearn), nhánh triển khai: **`phase/11`**. Làm các bước theo thứ tự dưới đây. Backend trên Vercel phục vụ `/health`, từ điển, AI (nếu bật) và nhận request OCR; PaddleOCR chạy trên máy Windows của bạn qua ngrok.

> **Trạng thái khi soạn:** `phase/11` cục bộ và `origin/phase/11` cùng commit `e17587b5`. Chưa tạo Vercel project, ngrok tunnel hay deployment trong hướng dẫn này. Thay các URL/secret ví dụ bằng giá trị của bạn.

## Bước 1 — Kiểm tra đúng code trên GitHub

Mở [`phase/11` trên GitHub](https://github.com/chinnn134/hanlearn/tree/phase/11). Ở thư mục gốc phải có `app.py`, `requirements.txt`, `.python-version`; trong `backend/app/` phải có `ocr_worker.py` và `services/remote_ocr.py`.

Nếu thao tác bằng PowerShell từ repository cục bộ:

```powershell
git switch phase/11
git status --short
git log -1 --oneline
```

`git status --short` nên trống trước khi chạy demo. Vercel **Root Directory là `./`**, không chọn `backend/`: import Python hiện dùng `backend.app...` và từ điển SQLite nằm tại `backend/data/dictionary/hanlearn_dictionary.sqlite3`.

## Bước 2 — Chuẩn bị secret dùng giữa Vercel và OCR local

Mở **PowerShell 1** tại thư mục gốc repo. Tạo và **gán trực tiếp** secret thật vào môi trường của cửa sổ này:

```powershell
$env:OCR_SERVICE_API_KEY = (& python -c "import secrets; print(secrets.token_urlsafe(48))").Trim()
$env:OCR_SERVICE_API_KEY.Length
```

Lệnh thứ hai phải in ra số **ít nhất 32** (thường là 64), không in secret. Để sao chép giá trị thật sang Vercel ở **Bước 6**, xem nó trong PowerShell 1 bằng `Write-Output $env:OCR_SERVICE_API_KEY`; giữ kín màn hình lúc đó. Lưu giá trị này vào nơi riêng bạn quản lý để dùng lại khi mở terminal mới: **không tạo secret mới sau mỗi lần khởi động worker nếu Vercel vẫn dùng secret cũ**. Không đưa secret vào Flutter, Git, ảnh chụp màn hình hoặc tin nhắn công khai. Vercel dùng `OCR_SERVICE_API_KEY` để gọi worker; worker từ chối request thiếu/sai secret.

Các chuỗi dạng `<SECRET_...>` trong tài liệu chỉ là chỗ trống minh họa; **không gán nguyên chuỗi đó**. Nếu bạn vừa gán nhầm, chạy lại lệnh tạo và gán ở trên trong **chính PowerShell 1** để thay giá trị sai.

## Bước 3 — Khởi động OCR worker trên máy Windows

Tiếp tục trong **PowerShell 1** tại thư mục gốc repo `D:\HOCTAP\DACN\HANLEARN`. Cài dependency OCR vào môi trường riêng nếu chưa cài:

```powershell
python -m venv .venv-ocr
.\.venv-ocr\Scripts\python.exe -m pip install -r backend\requirements-ocr.lock
```

Trong **cùng cửa sổ PowerShell 1**, đặt các biến còn lại rồi chạy worker. `OCR_SERVICE_API_KEY` đã được gán ở Bước 2; không thay bằng chuỗi mẫu:

```powershell
$env:APP_ENV='local'
$env:OCR_PROVIDER='paddleocr'
$env:OCR_TIMEOUT_SECONDS='90'
$env:OCR_ENABLE_MKLDNN='false'
$env:AI_PROVIDER='disabled'
.\.venv-ocr\Scripts\python.exe -m uvicorn backend.app.ocr_worker:create_worker `
  --factory --host 127.0.0.1 --port 8765 --workers 1
```

Lần đầu PaddleOCR có thể tải model nên cần chờ log báo worker sẵn sàng. Đừng đóng PowerShell 1. Worker chỉ nghe ở `127.0.0.1:8765`, chỉ mở hai route `/internal/health` và `/internal/ocr/recognize`.

Mở **PowerShell 2**, dán **secret thật** khi được nhắc rồi kiểm tra trước khi tạo tunnel:

```powershell
$ocrKey = Read-Host 'Dán OCR secret đã tạo ở Bước 2'
curl.exe -i http://127.0.0.1:8765/internal/health
curl.exe -i -H "X-OCR-Service-Key: $ocrKey" `
  http://127.0.0.1:8765/internal/health
```

Kết quả đúng: lệnh đầu **403**, lệnh thứ hai **200** và `{"status":"ok"}`. Nếu worker không khởi động, kiểm tra Python 3.13, `requirements-ocr.lock`, secret ≥32 ký tự và log tải model. Không dùng `backend.app.main:app` để mở tunnel; đó là backend đầy đủ, không phải worker riêng.

## Bước 4 — Mở ngrok HTTPS tunnel

Tạo tài khoản ngrok Free. Trên Windows, có thể [cài ngrok bằng Microsoft Store/WinGet](https://ngrok.com/download/windows):

```powershell
winget install ngrok -s msstore
ngrok version
ngrok config add-authtoken <NGROK_AUTHTOKEN_TU_DASHBOARD>
```

Lệnh `add-authtoken` chỉ cần chạy một lần. Trong **PowerShell 2**, chạy:

```powershell
ngrok http 8765
```

Ghi lại địa chỉ **HTTPS** trên dòng `Forwarding`, ví dụ `https://abc.ngrok-free.dev`. Tài khoản Free được cấp một dev domain ổn định khi khởi động lại agent; URL thực tế có thể kết thúc bằng `ngrok-free.dev` hoặc `ngrok-free.app`. Giữ PowerShell 2 mở trong lúc demo. [Hướng dẫn ngrok CLI](https://ngrok.com/docs/gateway/endpoints/agent-cli-quickstart)

Mở **PowerShell 3**, thử tunnel (thay domain và secret thật):

```powershell
$ocrKey = Read-Host 'Dán OCR secret đã tạo ở Bước 2'
curl.exe -i -H "X-OCR-Service-Key: $ocrKey" `
  https://abc.ngrok-free.dev/internal/health
```

Phải trả 200 JSON. Nếu ngrok báo endpoint offline/không kết nối được upstream, kiểm tra cả PowerShell 1 và 2. URL ngrok là public, nên giữ secret ở worker. Gói Free hiện có giới hạn 20.000 HTTP requests và 1 GB dữ liệu đi ra mỗi tháng; đủ cho một demo nhỏ nhưng nên kiểm tra [hạn mức mới nhất](https://ngrok.com/docs/pricing-limits).

## Bước 5 — Import GitHub repository vào Vercel

1. Mở [Vercel Dashboard](https://vercel.com/dashboard) → **Add New → Project** → kết nối GitHub → chọn `chinnn134/hanlearn`.
2. Đặt tên project, ví dụ `hanlearn-api`. Trong phần cấu hình build, chọn **Root Directory `./`**. Để Vercel nhận diện FastAPI từ `app.py` và `requirements.txt` ở root; không đặt Output Directory hoặc lệnh chạy Uvicorn thủ công. [FastAPI trên Vercel](https://vercel.com/docs/frameworks/backend/fastapi)
3. Vercel có thể chọn `main` làm Production Branch mặc định khi import. Sau khi tạo project, vào **Settings → Environments → Production → Branch Tracking**, đổi sang **`phase/11`**, rồi Save. Bước này quan trọng: nếu giữ `main`, các push sau vào `phase/11` chỉ tạo Preview. [Production branch của Vercel](https://vercel.com/docs/git)

Nếu lần import đầu tạo một deployment từ `main`, chưa dùng URL đó để test HanLearn. Sau khi đổi Branch Tracking và đặt biến môi trường ở bước tiếp theo, tạo deployment mới từ `phase/11`.

## Bước 6 — Đặt Environment Variables trên Vercel

Vào project → **Settings → Environment Variables**. Thêm các biến dưới đây cho **Production**. Dán giá trị, không kèm dấu nháy PowerShell; thay placeholder bằng giá trị thật:

| Tên biến | Giá trị |
| --- | --- |
| `APP_ENV` | `production` |
| `FIREBASE_PROJECT_ID` | `hanlearn-7553f` nếu Flutter vẫn dùng Firebase project hiện ghi trong `firebase_options.dart` |
| `ALLOWED_ORIGINS` | HTTPS origin chính xác của Flutter Web nếu đã host, ví dụ `https://web-cua-ban.example`; nếu demo chỉ Android, tạm dùng một HTTPS origin cụ thể bạn kiểm soát rồi cập nhật khi host Web |
| `OCR_PROVIDER` | `remote` |
| `OCR_SERVICE_URL` | URL **gốc** của ngrok ở bước 4, ví dụ `https://abc.ngrok-free.dev`; không thêm `/internal/ocr/recognize` |
| `OCR_SERVICE_API_KEY` | Secret tạo ở bước 2, giống hệt giá trị trên máy local |
| `OCR_TIMEOUT_SECONDS` | `100` |
  | `MAX_IMAGE_BYTES` | `4000000` |
| `AI_PROVIDER` | `disabled` khi deploy lần đầu |
| `FIREBASE_TOKEN_CLOCK_SKEW_SECONDS` | `0` |

Không đặt `FIREBASE_AUTH_EMULATOR_HOST` trên Vercel. `ALLOWED_ORIGINS` ở production phải được khai báo và dùng HTTPS; Android không phụ thuộc CORS, nhưng app vẫn cần biến này để khởi động. Chỉ đưa secret vào Vercel Environment Variables, không đưa vào source code. Nếu sửa biến sau deploy, **tạo deployment mới/redeploy** để áp dụng. [Cách quản lý biến](https://vercel.com/docs/environment-variables/managing-environment-variables)

## Bước 7 — Deploy đúng nhánh `phase/11`

Trong project Vercel, mở **Deployments → Create Deployment**. Nhập Git reference của nhánh `phase/11` (ví dụ `https://github.com/chinnn134/hanlearn/tree/phase/11`) và chọn tạo deployment. Nếu UI yêu cầu chọn cấu hình branch khi cùng commit có ở nhiều nhánh, chọn **`phase/11` / Production**. Kiểm tra deployment hiển thị commit mới trên nhánh này. [Tạo deployment từ Git reference](https://vercel.com/docs/git)

Nếu build lỗi, mở deployment → **Build Logs** để xem lỗi đầu tiên. Nếu build thành công nhưng request trả 500, xem **Function Logs** của deployment. Ghi URL Production dạng `https://<ten-project>.vercel.app`. Không cần cài PaddleOCR trên Vercel: `OCR_PROVIDER=remote` chỉ gửi ảnh tới máy local.

## Bước 8 — Kiểm tra API sau deploy

Trong PowerShell 3, thay URL thật:

```powershell
$apiUrl='https://<ten-project>.vercel.app'
curl.exe -i "$apiUrl/health"
curl.exe -i "$apiUrl/api/v1/dictionary/search?q=学习"
```

Kết quả đúng: `/health` trả **200** với `{"status":"ok"}`; tra từ **không có Firebase ID token** trả **401**. Sau đó đăng nhập Flutter bằng tài khoản test và tra một từ: có token hợp lệ thì API từ điển phải trả dữ liệu. `/health` 200 chỉ chứng minh FastAPI sống, chưa chứng minh SQLite/OCR hoạt động.

Nếu `/health` trả 500, kiểm tra `APP_ENV`, `FIREBASE_PROJECT_ID`, `ALLOWED_ORIGINS` và cấu hình OCR trong Vercel. Nếu từ điển có token mà trả 500, kiểm tra Function Logs và file SQLite đã được đóng gói ở `backend/data/dictionary/hanlearn_dictionary.sqlite3`.

## Bước 9 — Chạy Flutter và thử OCR đầu cuối

Trong **PowerShell 3** tại `D:\HOCTAP\DACN\HANLEARN\apps\flutter_app`:

```powershell
flutter devices
flutter pub get --enforce-lockfile
flutter run -d emulator-5554 `
  --dart-define=API_BASE_URL=https://<ten-project>.vercel.app
```

Thay `emulator-5554` bằng ID thiết bị thật. Đăng nhập, thử tra từ, rồi chọn ảnh JPEG/PNG nhỏ và bấm **Nhận dạng**. Flutter chỉ gọi Vercel; Vercel gọi tunnel; worker local trả kết quả. Build APK cũng phải truyền cùng `--dart-define=API_BASE_URL=...`.

Flutter hiện giới hạn ảnh ở **4 MB**; Vercel mặc định giới hạn toàn bộ multipart request ở **4.5 MB**. Ảnh lớn sẽ bị chặn trước khi tới OCR. Vercel có tùy chọn request 20 MiB ở Public Beta với điều kiện gói/cấu hình, nhưng hướng dẫn demo này dùng mức mặc định. [Vercel Functions limits](https://vercel.com/docs/functions/limitations)

Flutter Web phải chạy trên HTTPS origin trùng `ALLOWED_ORIGINS`. Web chạy cục bộ ở `http://localhost:3000` sẽ bị CORS của backend production chặn; để test Web local, dùng backend local với `APP_ENV=local`.

## Bước 10 — Kiểm tra lỗi theo chặng

| Triệu chứng | Chỗ kiểm tra trước |
| --- | --- |
| Vercel build lỗi | Root Directory `./`, branch `phase/11`, Build Logs, root `app.py`/`requirements.txt`. |
| `/health` 500 | Vercel Function Logs và các Environment Variables bắt buộc. |
| Worker local không khởi động | PowerShell 1, venv OCR, model download, secret dài ít nhất 32 ký tự. |
| Tunnel không trả 200 | PowerShell 2, URL HTTPS đúng, port `8765`, worker còn chạy. |
| OCR 403 tại worker | Secret ở Vercel và local khác nhau. |
| OCR 503 tại Flutter | Máy local/tunnel ngắt, URL ngrok sai hoặc worker trả lỗi. |
| OCR 504 | Inference quá lâu; thử ảnh nhỏ, kiểm tra timeout 90/100/125 giây theo ba chặng. |
| OCR 413 | Giảm kích thước ảnh hoặc đổi sang JPEG. |
| Flutter Web báo CORS | Sửa `ALLOWED_ORIGINS` thành đúng HTTPS origin rồi redeploy. |

Khi demo xong, có thể dừng worker và ngrok; `/health` và từ điển trên Vercel vẫn phục vụ, riêng OCR sẽ không sẵn sàng. Xem thêm [tài liệu kiến trúc và giới hạn của phương án](vercel-python-backend.md).
