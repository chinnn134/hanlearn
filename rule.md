# Quy tắc thực thi HanLearn AI

> Phiên bản 3.4, theo CR-001 đến CR-012; cập nhật workflow ngày 2026-11-30. Đọc cùng `plan.md`, `kanban_management.md` và `HanLearn_AI_SOLO_PHASE_PLAN.md` trước mỗi lượt.

## 1. Nguồn yêu cầu và cập nhật

1. Yêu cầu mới rõ ràng từ người dùng là chỉ đạo hiện hành. Tài liệu nguồn là baseline mục tiêu/MVP; `plan.md` là roadmap hiện hành. CR-001 thay đổi **thứ tự**: hoàn thành core trước, OCR và AI tích hợp cuối.
2. Không âm thầm bỏ hoặc hạ chuẩn yêu cầu gốc. Nếu cập nhật xung đột mục tiêu/stack/DoD cuối, ghi phần xung đột và tác động để người dùng quyết định; tiếp tục phần độc lập đã rõ.
3. Mỗi cập nhật có ID/ngày/nguồn/lý do/tác động/quyết định/trạng thái trong `plan.md`. Sửa tất cả mục bị ảnh hưởng: roadmap, dependency, checklist, DoD, test, nghiệm thu. Ràng buộc lâu dài phải sửa file này cùng lượt. Giữ dấu vết quyết định bị thay thế.

## 2. Thứ tự và ranh giới

1. Làm tuần tự Phase 00–08 cho bản core: kiến trúc, khởi tạo, Auth/Firestore, từ điển và nhập tay, Flashcard/Quiz/lịch ôn, dashboard, UI ảnh/contract, test, build/demo.
2. Sau cổng core làm Phase 09 OCR thật và Phase 10 AI thật. Phase 11 là phase nâng cấp chéo feature/UI đã có; Phase 12 mới là nghiệm thu, báo cáo và release đầy đủ. Chỉ mở Phase 12 khi người dùng yêu cầu rõ; cả OCR, AI, các nâng cấp được chấp nhận và Phase 12 phải xong trước khi gọi MVP hoàn chỉnh.
3. Trước OCR, nhập/dán văn bản thủ công; scanner nói rõ chưa cấu hình OCR. Mock/stub/contract test không phải bằng chứng OCR/AI thật. Bản core phải gắn nhãn core.
4. OCR có thể là service riêng. Dùng backend adapter/API contract; không hardcode endpoint/payload/model chưa chốt. Nếu service ngoài không cho truy cập pipeline, chỉ báo thực nghiệm quan sát được.
5. AI dùng API key qua backend, provider/model chọn ở Phase 10. Key không ở Flutter/Git/log. Dữ liệu từ điển có nguồn là chuẩn; AI có nhãn, validation/quota/fallback, không ghi đè từ điển.
6. Kiến trúc bắt buộc theo CR-002: một codebase Flutter/Dart phục vụ **cả Web và Android**; backend viết bằng **Python** (FastAPI/Pydantic theo kế hoạch). Không coi một nền tảng đã chạy là hoàn thành cả hai. Không thay công nghệ của từng thành phần khi chưa được người dùng quyết định.

## 3. Chất lượng và bằng chứng

1. Giữ Flutter/Dart/Riverpod cho **Web và Android**, Python/FastAPI/Pydantic cho backend, Firebase Auth/Firestore/Rules; thiết kế mở cho OCR service (PaddleOCR là lựa chọn gốc) và AI API. Đổi stack cần quyết định rõ của người dùng.
2. Rules giới hạn UID/field/type và test hai tài khoản. Không đưa secrets/service account/ảnh nhạy cảm vào Git; `.env.example` không có giá trị thật.
3. File secret cục bộ `.env` phải nằm nguyên trong working tree và **không bao giờ được đưa vào Git stash**, kể cả stash tự động của GitHub Desktop/Codex hoặc stash có `--include-untracked`/`--all`. Trước checkout/reset/công cụ tự stash phải xác nhận `.env` được bảo vệ bởi `.git/info/exclude`; không checkout branch lịch sử thiếu `.gitignore` nếu lớp bảo vệ này chưa tồn tại. Khi cần stash thay đổi khác, phải loại mọi secret khỏi phạm vi rồi xác nhận `.env` vẫn tồn tại và không xuất hiện trong stash. Không apply/drop/rewrite stash chứa secret nếu chưa sao lưu cấu hình và được người dùng cho phép rõ.
4. Một phase chính tại một thời điểm, chỉ chuyển khi DoD có bằng chứng trên cả Flutter Web và Flutter Android đối với chức năng người dùng, cùng backend Python chạy/test được đối với API. Thiếu service, key, thiết bị hoặc môi trường thì ghi `BLOCKED`/`NOT VERIFIED` và điều kiện gỡ chặn; không nhận đạt bằng mock.
5. Trước code nêu mục tiêu, file dự kiến, cách làm/test/rủi ro. Sau code cập nhật `plan.md` với file/lệnh/kết quả/blocker/bước tiếp theo và báo người dùng.
6. API đổi phải cập nhật contract/schema/client/test. Bug fix có kiểm tra hồi quy phù hợp. Xử lý loading/empty/error, offline, timeout/retry và quyền truy cập; giữ lớp UI/provider/repository/service.
7. OCR có ground truth, dev/test cố định, normalize định trước, raw predictions và metadata model/service/máy; báo CER/latency/cỡ mẫu thật dù không đạt mục tiêu. `hanlearn-synthetic-v1` phải giữ nguyên 200 ảnh, hash và split 160/40; không tune trên test, không thay ground truth bằng prediction. Baseline CER 0 của tập synthetic phải luôn đi kèm cảnh báo ceiling effect và tuyệt đối không được gọi là chất lượng camera hoặc khả năng tổng quát. OpenCV `gray-clahe` giữ ở chế độ thí nghiệm, không bật mặc định trước khi qua dataset camera có quyền dùng; test split không được dùng để chọn biến thể. Dữ liệu camera mới phải có quyền dùng và manifest riêng. AI có rubric thủ công, không lấy model tự chấm làm kết luận.
8. **Một phase = một branch cục bộ** tên `phase/00` đến `phase/12`. Riêng Phase 11 là branch nâng cấp tổng hợp: mọi sửa đổi feature/UI/schema/corpus của phần đã có đều làm trực tiếp trên `phase/11`, **không quay lại branch phase cũ**. `phase/12` chỉ được tạo hoặc mở khi người dùng yêu cầu bắt đầu kiểm thử cuối. Khi một phase được người dùng xác nhận hoàn tất, cập nhật `main` bằng fast-forward cục bộ (`git merge --ff-only`), không ép merge hoặc xóa branch sớm. Branch phase đã đóng là mốc lịch sử bất biến: chỉ tích hợp theo chiều `phase → main`; tuyệt đối không merge/rebase/reset `main → phase cũ`, không fast-forward phase cũ lên commit của phase sau, trừ khi người dùng yêu cầu rõ một thao tác sửa ref. Trước và sau mọi thao tác branch phải kiểm tra tip/parent và danh sách commit ngoài phase.
9. Ngoài Phase 11, quy tắc mặc định vẫn là **một issue nhỏ = đúng một commit mới trên branch phase**, có mã `HL-xx-yy`, diff/test và tài liệu cùng issue. **Ngoại lệ Phase 11 theo CR-009:** người dùng tự `git add` và tự tạo commit sau khi xem thay đổi; trợ lý không tự stage, commit, amend, rebase hoặc đổi message. Trợ lý chỉ đọc lại từng commit và chỉnh tên/history khi người dùng yêu cầu rõ. Trong lúc chưa có commit, trợ lý phải giữ diff có phạm vi rõ, báo file/test đã đổi và không làm mất thay đổi của người dùng.
10. **Không `git push`** branch hay `main` khi người dùng chưa yêu cầu rõ. Mọi commit/merge theo workflow này chỉ ở máy cục bộ.
11. Quản lý task theo các issue trong `kanban_management.md` và GitHub Projects khi đã tạo; giữ mã `HL-xx-yy` ổn định. Khi yêu cầu mới đổi plan, cập nhật issue/tiêu chí/phụ thuộc/phase tương ứng trong backlog và trên Kanban trong cùng lượt. Không chuyển issue sang Done chỉ vì có commit; cần đạt tiêu chí và bằng chứng kiểm tra.

## 4. Cổng hiện tại

Phase 00–10 đã đạt DoD cục bộ. `phase/11` là branch duy nhất cho các nâng cấp feature/UI. Corpus OpenCidian hiện có 12.000 mục: 11.773 có HSK và 227 có nghĩa Việt hợp lệ nhưng thiếu HSK; HSK là tùy chọn, SQLite/manifest/checksum/report phải tiếp tục đồng bộ và không dùng AI làm canonical. Trong Phase 11 người dùng tự commit; trợ lý không tự commit và không push. Phase 12 là kiểm thử/nghiệm thu cuối, chưa được bắt đầu. PaddleOCR tag v3.7.0/PP-OCRv6 medium và mọi cổng Phase 09 giữ nguyên. AI chỉ dùng endpoint Gemini chính thức và model `gemini-3.5-flash-lite`; key chỉ ở backend `.env` ignored/secret store. Rubric 30 mẫu giữ kết quả trung thực 27 đạt/3 lỗi nghiêm trọng. Bản hiện tại vẫn là `0.8.0-core`; chỉ tag `v1.0.0-mvp` sau Phase 12 đầy đủ.
