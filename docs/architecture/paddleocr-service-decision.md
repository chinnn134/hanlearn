# Quyết định OCR service — PaddleOCR nội bộ

Ngày quyết định: 2026-11-22

Issue: `HL-09-01`

Trạng thái: accepted

## Quyết định

HanLearn dùng PaddleOCR chính chủ làm OCR service nội bộ trong backend Python. Source tham chiếu được clone ngoài repository tại `D:\Tools\PaddleOCR-v3.7.0`; bản pin là tag `v3.7.0`, commit `b03f46425e8ff4442b268ce449e3eef758146cd4`, giấy phép Apache-2.0.

Runtime pin:

- Python 3.13 trên Windows x86-64;
- `paddleocr==3.7.0`;
- `paddlepaddle==3.3.1` CPU wheel;
- pipeline `PP-OCRv6` với `PP-OCRv6_medium_det` và `PP-OCRv6_medium_rec`;
- engine Paddle static, `device=cpu`;
- tắt document orientation, unwarping và text-line orientation ở baseline để chỉ load hai model cần thiết.

`requirements-ocr.in` chứa dependency trực tiếp; `requirements-ocr.lock` là snapshot đầy đủ của môi trường đã cài và kiểm tra. Model binary/cache không commit vào Git. Cache cục bộ được đặt ở `D:\ModelCache\HanLearn\PaddleX` qua `PADDLE_PDX_CACHE_HOME` để không dùng ổ hệ thống. Lần bootstrap đầu tải model chính thức; mọi báo cáo thực nghiệm phải lưu tên model, package version, device và hash/metadata cache quan sát được.

Kiểm chứng môi trường ngày 2026-11-22:

- import `paddle`, `paddleocr`, `paddlex` pass; `pip check` không có dependency vỡ;
- `paddle.is_compiled_with_cuda()` là `False`, đúng baseline CPU;
- pipeline khởi tạo thành công đúng hai model đã pin;
- cache detection 62.299.843 bytes, SHA-256 file weights `85218D2E3D98F5A21C58B4220627BE923A97AEE5DB3CC71F39536AB31AC53960`;
- cache recognition 76.864.039 bytes, SHA-256 file weights `1B01C79A914587933F615569E75DE54F2E638EBB5D3F3B3C1B38C24EDE8C7319`.

Máy có HTTPS inspection nên tải trực tiếp từ BOS báo lỗi CA; PaddleX fallback sang repository Hugging Face chính thức và tải đủ model. Không tắt TLS verification. Metadata cache giữ commit model detection `8e0f56fb2ef86b461d99cfc7ac5c137738985f61` và recognition `e5a92bcbc5cc1b494628e458d267778f0704fd7c`.

Inference thật đầu tiên phát hiện lỗi OneDNN/PIR của PaddlePaddle 3.3.1 Windows CPU, trùng upstream [Paddle issue #79749](https://github.com/PaddlePaddle/Paddle/issues/79749); PR sửa upstream vẫn chưa merge tại thời điểm kiểm tra. Baseline vì vậy khóa `OCR_ENABLE_MKLDNN=false`. Với model medium, giới hạn detection `max=960` và ảnh JPEG 700×350 chính thức từ PaddleOCR, route HanLearn trả 200, 25 detection, 18.788 ms; đây là smoke latency, chưa phải kết quả dataset/CER Phase 09.

## Kiến trúc service

Route hiện có `POST /api/v1/ocr/recognize` tiếp tục là contract duy nhất cho Flutter. Backend tạo đúng một `PaddleOcrProvider` khi ứng dụng khởi động và tái sử dụng pipeline cho mọi request; không load model trong handler. Inference đồng bộ chạy ngoài event loop, có giới hạn concurrency và timeout ở adapter. Ảnh chỉ tồn tại trong bộ nhớ trong request, không ghi file mặc định.

Flutter không gọi PaddleOCR trực tiếp và không biết model path. ID token Firebase, giới hạn JPEG/PNG/byte/pixel và error envelope hiện có vẫn được giữ. `OCR_PROVIDER=paddleocr` mới bật provider thật; giá trị trống/`disabled` giữ `503 SERVICE_NOT_CONFIGURED`. `OCR_SERVICE_URL`/key được giữ cho adapter service ngoài tương lai nhưng không dùng trong lựa chọn hiện tại.

## Lý do chọn baseline

PaddleOCR v3.7.0 là tag chính thức người dùng yêu cầu. Tài liệu trong tag xác nhận Python 3.13, pipeline PP-OCRv6 mặc định dùng cặp model medium, hỗ trợ Windows/CPU và khuyến nghị Paddle static engine trước. CPU được chọn làm baseline tái lập vì wheel đang cài là CPU và không phụ thuộc CUDA/cuDNN; RTX 3050 Ti 4 GB chỉ được thử sau bằng issue riêng nếu có wheel GPU tương thích.

## Contract và giới hạn

- Input: một ảnh JPEG/PNG đã qua validation, tối đa 8 MiB và 20 MP theo contract hiện tại.
- Output HanLearn: text theo thứ tự dòng từ pipeline; mỗi detection có quadrilateral integer, confidence và provider version.
- Timeout cấu hình 1–120 giây, mặc định 30 giây; timeout không hủy được native inference đang chạy nên service chỉ cho một inference đồng thời ở baseline.
- Chỉ nhắm chữ Hán giản thể in và văn bản tổng quát. Chữ viết tay, PDF nhiều trang, bảng/công thức, seal và VLM ngoài phạm vi.
- Không nhận accuracy từ benchmark upstream là kết quả HanLearn. Phase 09 vẫn phải đo CER/latency/failure trên dataset cố định của dự án.

## Nguồn chính thức

- Repository/tag: <https://github.com/PaddlePaddle/PaddleOCR/tree/v3.7.0>
- Quick start: `docs/quick_start.en.md` trong source pin.
- PP-OCRv6: `docs/version3.x/algorithm/PP-OCRv6/PP-OCRv6.en.md` trong source pin.
- Serving guidance: `docs/version3.x/inference_deployment/serving/serving.en.md` trong source pin.
- License: `LICENSE` trong source pin, Apache License 2.0.
