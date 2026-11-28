# Quy tắc thực thi HanLearn AI

> Phiên bản 3.2, theo CR-001 đến CR-008; cập nhật cổng thực thi ngày 2026-11-28. Đọc cùng `plan.md`, `kanban_management.md` và `HanLearn_AI_SOLO_PHASE_PLAN.md` trước mỗi lượt.

## 1. Nguồn yêu cầu và cập nhật

1. Yêu cầu mới rõ ràng từ người dùng là chỉ đạo hiện hành. Tài liệu nguồn là baseline mục tiêu/MVP; `plan.md` là roadmap hiện hành. CR-001 thay đổi **thứ tự**: hoàn thành core trước, OCR và AI tích hợp cuối.
2. Không âm thầm bỏ hoặc hạ chuẩn yêu cầu gốc. Nếu cập nhật xung đột mục tiêu/stack/DoD cuối, ghi phần xung đột và tác động để người dùng quyết định; tiếp tục phần độc lập đã rõ.
3. Mỗi cập nhật có ID/ngày/nguồn/lý do/tác động/quyết định/trạng thái trong `plan.md`. Sửa tất cả mục bị ảnh hưởng: roadmap, dependency, checklist, DoD, test, nghiệm thu. Ràng buộc lâu dài phải sửa file này cùng lượt. Giữ dấu vết quyết định bị thay thế.

## 2. Thứ tự và ranh giới

1. Làm tuần tự Phase 00–08 cho bản core: kiến trúc, khởi tạo, Auth/Firestore, từ điển và nhập tay, Flashcard/Quiz/lịch ôn, dashboard, UI ảnh/contract, test, build/demo.
2. Sau cổng core mới làm Phase 09 OCR thật và Phase 10 AI thật, rồi Phase 11 nghiệm thu đầy đủ. Có thể đổi thứ tự 09/10 nếu ghi quyết định; cả hai phải xong trước khi gọi MVP hoàn chỉnh.
3. Trước OCR, nhập/dán văn bản thủ công; scanner nói rõ chưa cấu hình OCR. Mock/stub/contract test không phải bằng chứng OCR/AI thật. Bản core phải gắn nhãn core.
4. OCR có thể là service riêng. Dùng backend adapter/API contract; không hardcode endpoint/payload/model chưa chốt. Nếu service ngoài không cho truy cập pipeline, chỉ báo thực nghiệm quan sát được.
5. AI dùng API key qua backend, provider/model chọn ở Phase 10. Key không ở Flutter/Git/log. Dữ liệu từ điển có nguồn là chuẩn; AI có nhãn, validation/quota/fallback, không ghi đè từ điển.
6. Kiến trúc bắt buộc theo CR-002: một codebase Flutter/Dart phục vụ **cả Web và Android**; backend viết bằng **Python** (FastAPI/Pydantic theo kế hoạch). Không coi một nền tảng đã chạy là hoàn thành cả hai. Không thay công nghệ của từng thành phần khi chưa được người dùng quyết định.

## 3. Chất lượng và bằng chứng

1. Giữ Flutter/Dart/Riverpod cho **Web và Android**, Python/FastAPI/Pydantic cho backend, Firebase Auth/Firestore/Rules; thiết kế mở cho OCR service (PaddleOCR là lựa chọn gốc) và AI API. Đổi stack cần quyết định rõ của người dùng.
2. Rules giới hạn UID/field/type và test hai tài khoản. Không đưa secrets/service account/ảnh nhạy cảm vào Git; `.env.example` không có giá trị thật.
3. Một phase chính tại một thời điểm, chỉ chuyển khi DoD có bằng chứng trên cả Flutter Web và Flutter Android đối với chức năng người dùng, cùng backend Python chạy/test được đối với API. Thiếu service, key, thiết bị hoặc môi trường thì ghi `BLOCKED`/`NOT VERIFIED` và điều kiện gỡ chặn; không nhận đạt bằng mock.
4. Trước code nêu mục tiêu, file dự kiến, cách làm/test/rủi ro. Sau code cập nhật `plan.md` với file/lệnh/kết quả/blocker/bước tiếp theo và báo người dùng.
5. API đổi phải cập nhật contract/schema/client/test. Bug fix có kiểm tra hồi quy phù hợp. Xử lý loading/empty/error, offline, timeout/retry và quyền truy cập; giữ lớp UI/provider/repository/service.
6. OCR có ground truth, dev/test cố định, normalize định trước, raw predictions và metadata model/service/máy; báo CER/latency/cỡ mẫu thật dù không đạt mục tiêu. `hanlearn-synthetic-v1` phải giữ nguyên 200 ảnh, hash và split 160/40; không tune trên test, không thay ground truth bằng prediction. Baseline CER 0 của tập synthetic phải luôn đi kèm cảnh báo ceiling effect và tuyệt đối không được gọi là chất lượng camera hoặc khả năng tổng quát. OpenCV `gray-clahe` giữ ở chế độ thí nghiệm, không bật mặc định trước khi qua dataset camera có quyền dùng; test split không được dùng để chọn biến thể. Dữ liệu camera mới phải có quyền dùng và manifest riêng. AI có rubric thủ công, không lấy model tự chấm làm kết luận.
7. **Một phase = một branch cục bộ** tên `phase/00` đến `phase/11`. Trợ lý chịu trách nhiệm tự tạo branch của phase đang mở từ `main` sau khi phase trước đạt DoD và đã được tích hợp cục bộ; người dùng không phải tạo branch hộ. Trợ lý kiểm tra branch trước mỗi task và chỉ làm issue thuộc phase đó. Không tạo branch phase sau để triển khai sớm. Khi toàn phase đạt DoD, trợ lý cập nhật `main` bằng fast-forward cục bộ (`git merge --ff-only`), không tạo merge commit. Nếu fast-forward không được, kiểm tra và xử lý lịch sử trước; không ép merge. Không xóa branch trước khi xác nhận tích hợp thành công.
8. **Một issue nhỏ = đúng một commit mới trên branch phase.** Trợ lý chịu trách nhiệm tự kiểm tra diff/test, `git add` đúng file và tạo commit sau khi issue đạt tiêu chí; người dùng không phải commit hộ. Dùng mã issue ổn định `HL-xx-yy` trong commit subject, ví dụ `feat(dictionary): add search API [HL-03-03]`; nếu có GitHub issue `#...`, ghi thêm trong body. Gộp code, test và cập nhật `plan.md`/docs của cùng issue vào commit đó. Nếu việc vượt 2 ngày hoặc chứa hai kết quả độc lập, tách thành issue nhỏ trước khi code. Không gom nhiều issue vào một commit, không tạo commit không có issue trên branch phase. Sửa lỗi phát hiện trước khi sang issue kế tiếp bằng cách hoàn thiện commit của **chính issue đó**; lỗi phát hiện về sau phải có issue riêng. Nếu chưa đạt tiêu chí/không thể commit, giữ issue mở và ghi blocker, không nhận hoàn thành.
9. **Không `git push`** branch hay `main` khi người dùng chưa yêu cầu rõ. Mọi commit/merge theo workflow này chỉ ở máy cục bộ.
10. Quản lý task theo các issue trong `kanban_management.md` và GitHub Projects khi đã tạo; giữ mã `HL-xx-yy` ổn định. Khi yêu cầu mới đổi plan, cập nhật issue/tiêu chí/phụ thuộc/phase tương ứng trong backlog và trên Kanban trong cùng lượt. Không chuyển issue sang Done chỉ vì có commit; cần đạt tiêu chí và bằng chứng kiểm tra.

## 4. Cổng hiện tại

Người dùng đã xác nhận bắt đầu và yêu cầu tiếp tục không dừng xin xác nhận giữa các issue đã rõ. Phase 00–10 đã đạt DoD cục bộ sau gate tổng hợp HL-10-06; fast-forward `main` và `phase/11` trước khi làm nghiệm thu cuối; không push. PaddleOCR tag v3.7.0/PP-OCRv6 medium và mọi cổng Phase 09 giữ nguyên. AI chỉ dùng endpoint Gemini chính thức và model `gemini-3.5-flash-lite`; provider mặc định `disabled`, key chỉ ở backend `.env` ignored/secret store và không được log/gửi Flutter. Retry tối đa 2 attempts chỉ cho network/5xx; timeout/429 không retry. Rate/quota theo UID trả `Retry-After`; limiter in-memory chỉ dành cho demo một process. Flutter chỉ gọi AI chủ động, luôn gắn nhãn/provider và giữ từ điển khi lỗi. Rubric 30 mẫu phải giữ nguyên kết quả trung thực: 27 đạt, 3 lỗi nghiêm trọng (`一`, `没关系`, `累`) và chưa có review chuyên gia độc lập; không dùng output làm canonical hay tự tuyên bố AI luôn đúng. Bản hiện tại vẫn là `0.8.0-core`; chỉ tag `v1.0.0-mvp` sau Phase 11 đầy đủ. Dashboard, Firebase Auth/Rules, retry 401, emulator loopback, Android debug-only cleartext, corpus có nguồn và mọi quy tắc Phase 00–10 giữ nguyên. Mỗi issue đúng một commit và không push.
