# HanLearn — nội dung bộ slide bảo vệ và tự đánh giá Milestone Rubric

Ngày chuẩn bị: 2026-12-01  
Phạm vi: bộ slide bảo vệ 8–10 trang, không chứa code  
Trạng thái dự án dùng để soạn: Phase 00–10 đã đạt cổng cục bộ; Phase 11 đang nâng cấp; Phase 12 chưa bắt đầu

## 1. Mục đích tài liệu

Tài liệu này là nguồn nội dung để thiết kế slide, viết lời thuyết trình và tự kiểm tra mức độ hoàn thành trước Hội đồng. Đây chưa phải file trình chiếu cuối cùng. Khi Phase 12 bắt đầu, phải cập nhật lại URL triển khai, APK, số lượng test, ảnh giao diện, kết quả E2E và trạng thái release.

Thông điệp trung tâm nên giữ xuyên suốt:

> HanLearn là hệ thống học từ vựng tiếng Trung đa nền tảng, kết hợp từ điển có nguồn, quy trình học lặp lại, OCR chữ Hán in và AI giải thích có kiểm soát; mọi kết quả AI/OCR đều được công bố cùng giới hạn thay vì được xem là đúng tuyệt đối.

## 2. Nguyên tắc trình bày trước Hội đồng

- Mỗi slide chỉ truyền đạt một ý chính; ưu tiên ảnh, sơ đồ, biểu đồ và con số lớn hơn đoạn văn dài.
- Không hiển thị source code, API key, token, UID thật, email thử nghiệm hoặc nội dung file `.env`.
- Không tuyên bố OCR đạt 100% ngoài tập synthetic; CER 0 chỉ đúng trên tập kiểm soát đã mô tả.
- Không tuyên bố AI luôn đúng; kết quả thật là 27/30 mẫu đạt và 3/30 có lỗi nghiêm trọng.
- Không gọi phiên bản hiện tại là `v1.0.0-mvp` khi Phase 12 chưa hoàn thành.
- Phân biệt rõ “đã build/test cục bộ” với “đã triển khai production công khai”.
- Mọi số liệu trên slide cần dẫn về artifact hoặc báo cáo trong repository.

## 3. Cấu trúc đề xuất — 10 slide

### Slide 1 — HanLearn: Chinese Vocabulary Learning with OCR and Controlled AI

Mục tiêu: giới thiệu đề tài, người thực hiện và giá trị chính trong 20–30 giây.

Nội dung trên slide:

- Tên đề tài: HanLearn AI.
- Một ứng dụng Flutter cho Web và Android.
- Backend Python/FastAPI, Firebase, PaddleOCR và Gemini.
- Tên sinh viên, giảng viên hướng dẫn, đơn vị và ngày bảo vệ.
- Một câu định vị: “Ảnh chữ Hán → nhận dạng → tra cứu → lưu → học → theo dõi tiến độ”.

Hình ảnh nên dùng:

- Logo HanLearn và một mockup Web đặt cạnh màn hình Android.
- Một ảnh chữ Hán đi qua các bước OCR, Dictionary và Flashcard.

Lời trình bày gợi ý:

“HanLearn giải quyết một quy trình học liền mạch: người học có thể nhận dạng chữ Hán in từ ảnh, kiểm tra lại kết quả, tra nghĩa có nguồn, lưu từ và ôn tập trên cả Web lẫn Android.”

### Slide 2 — Problem, Users and Project Goals

Mục tiêu: trả lời vì sao đề tài cần thiết và sản phẩm phục vụ ai.

Nội dung trên slide:

- Người mới học thường phải dùng nhiều công cụ rời rạc cho nhận dạng, tra từ và ôn tập.
- Kết quả OCR có thể sai; nội dung AI có thể không tự nhiên hoặc lệch nghĩa.
- Dữ liệu học cần đồng bộ và tách biệt theo từng tài khoản.
- Mục tiêu: hợp nhất quy trình học, cho phép người dùng sửa kết quả OCR và giữ từ điển có nguồn làm dữ liệu chuẩn.

Đối tượng chính:

- Người học tiếng Trung sơ cấp–trung cấp.
- Sinh viên cần lưu, ôn và theo dõi từ vựng.
- Người chấm cần xem được bằng chứng chức năng và kết quả định lượng.

Ngoài phạm vi hiện tại:

- Chữ viết tay tự do.
- Chấm phát âm, hội thoại giọng nói và mạng xã hội học tập.
- Khẳng định AI/OCR đúng tuyệt đối trong mọi điều kiện.

### Slide 3 — Solution Scope and User Journey

Mục tiêu: cho Hội đồng thấy sản phẩm đã giải quyết vấn đề bằng một luồng cụ thể.

Luồng chính:

1. Đăng ký hoặc đăng nhập bằng Firebase Authentication.
2. Chụp/chọn ảnh chữ Hán in hoặc nhập văn bản thủ công.
3. PaddleOCR trả văn bản, vùng chữ và confidence.
4. Người dùng xem, sửa và xác nhận kết quả trước khi tra cứu.
5. Backend tra Hanzi/Pinyin/nghĩa Việt từ SQLite OpenCidian.
6. Người dùng lưu từ, học Flashcard, làm Quiz và ôn theo lịch.
7. Dashboard tổng hợp từ đã lưu, đã học, đến hạn và kết quả gần đây.
8. Gemini tạo giải thích/ví dụ có nhãn AI; lỗi không làm mất dữ liệu từ điển.

Điểm nhấn thiết kế:

- Human-in-the-loop: OCR luôn có bước sửa và xác nhận.
- Canonical-first: AI chỉ bổ sung nội dung, không ghi đè từ điển.
- Một codebase Flutter phục vụ hai nền tảng.

Hình ảnh nên dùng:

- Sơ đồ hành trình ngang gồm 6–8 biểu tượng.
- Hai nhánh đầu vào “Image” và “Manual text” hội tụ tại Dictionary.

### Slide 4 — System Architecture and Security Boundaries

Mục tiêu: giải thích kiến trúc ở mức hệ thống, không trình bày code.

Các thành phần:

- Flutter Web và Flutter Android dùng chung lớp giao diện, điều hướng và nghiệp vụ client.
- Firebase Authentication xác thực người dùng.
- Cloud Firestore lưu hồ sơ, saved words, lịch ôn và quiz theo UID.
- Python/FastAPI xác minh Firebase ID token trước các API được bảo vệ.
- SQLite read-only cung cấp corpus từ điển ở backend.
- PaddleOCR xử lý ảnh; Gemini tạo giải thích có kiểm soát.

Biên bảo mật:

- Gemini API key chỉ nằm ở backend environment/secret store, không nằm trong Flutter hoặc Git.
- Firestore Rules giới hạn quyền theo UID và schema.
- Ảnh không được lưu dài hạn mặc định.
- CORS dùng allowlist; lỗi mạng được che chi tiết kỹ thuật.
- AI có quota, retry có giới hạn và fallback về từ điển.

Hình ảnh nên dùng:

- Sơ đồ khối: Web/Android ↔ Firebase; Web/Android ↔ FastAPI ↔ SQLite/PaddleOCR/Gemini.
- Dùng màu riêng cho client, backend, dữ liệu và dịch vụ ngoài.

### Slide 5 — Core Learning Features and Dictionary Upgrade

Mục tiêu: chứng minh sản phẩm không chỉ là demo OCR/AI mà có một vòng học hoàn chỉnh.

Chức năng chính:

- Đăng nhập, hồ sơ và đồng bộ dữ liệu giữa Web/Android.
- Tra Hanzi/Pinyin, xem nguồn và lưu/bỏ lưu từ.
- Flashcard, Quiz, lịch ôn bốn mức và Today Review.
- Dashboard tiến độ, lịch sử quiz và trạng thái cache/sync.
- Loading, empty, error, retry và responsive layout.

Corpus hiện tại:

- 12.000 mục OpenCidian trong SQLite backend.
- 11.773 mục có HSK.
- 227 mục không có HSK nhưng có nghĩa Việt hợp lệ; HSK là trường tùy chọn.
- Manifest, checksum và build report được tái tạo; nguồn và giấy phép được giữ nguyên.
- AI không được dùng để tạo nghĩa canonical.

Hình ảnh nên dùng:

- Một dải ảnh Dictionary → Saved Words → Flashcard → Quiz → Dashboard.
- Biểu đồ donut 11.773 có HSK và 227 không HSK.

### Slide 6 — OCR Method, Experiment and Honest Interpretation

Mục tiêu: trình bày phần nghiên cứu định lượng quan trọng nhất.

Cấu hình đã kiểm chứng:

- PaddleOCR 3.7.0, PaddlePaddle 3.3.1.
- PP-OCRv6 medium detection/recognition, CPU.
- Tập `hanlearn-synthetic-v1`: 200 ảnh, gồm 160 dev và 40 test.
- Năm điều kiện cân bằng: clear, multiline, low contrast, blur và skew.
- Chỉ số: raw CER, normalized CER, failure rate, median và p95 latency.

Kết quả baseline:

- 200/200 ảnh xử lý thành công; failure rate 0%.
- Raw CER và normalized CER đều bằng 0 trên tập synthetic cố định.
- Median latency: 6.476,5 ms.
- P95 latency: 7.623,1 ms.
- Tổng inference khoảng 20,75 phút trên CPU.

Thí nghiệm preprocessing:

- Gray + CLAHE được thử trên dev, không dùng test để chọn biến thể.
- CER vẫn bằng 0.
- Median inference giảm 37,64%; p95 giảm 32,09%.
- Chưa bật mặc định vì chưa có dataset camera đủ đại diện.

Giới hạn phải nói rõ:

- CER 0 là ceiling effect trên một font/layout kiểm soát.
- Chưa chứng minh hiệu năng trên ảnh camera thật, biển hiệu, font khác hoặc chữ viết tay.
- Cần dataset camera có quyền sử dụng trước khi kết luận khả năng tổng quát.

Hình ảnh nên dùng:

- Bảng 5 nhóm ảnh và biểu đồ latency.
- Một hộp cảnh báo màu vàng: “CER 0 ≠ OCR hoàn hảo ngoài thực tế”.

### Slide 7 — Controlled AI Explanation and Rubric Results

Mục tiêu: chứng minh AI được tích hợp có kiểm soát và được đánh giá thủ công.

Cách dùng AI:

- Gemini `gemini-3.5-flash-lite` được gọi qua backend.
- Input dựa trên Hanzi/Pinyin/nghĩa Việt canonical.
- Output có schema, nhãn AI và provider version.
- AI không ghi vào corpus, không thay đáp án chuẩn.
- Quota ứng dụng: 2 request/phút và 20 request/24 giờ theo UID.
- Network/5xx chỉ retry một lần; timeout/429 không retry.

Kết quả rubric 30 mẫu:

- Structured output hợp lệ: 30/30.
- Đạt rubric: 27/30, tương đương 90%.
- Lỗi nghiêm trọng: 3/30, tương đương 10%.
- Median latency: 1.639,5 ms; p95: 2.024 ms.

Ba lỗi cần công bố:

- `一`: ví dụ Hán, Pinyin và bản dịch không đồng nhất.
- `没关系`: ngữ dụng trả lời lời cảm ơn không tự nhiên.
- `累 (léi)`: ví dụ không minh họa đúng nghĩa canonical đã cung cấp.

Diễn giải:

- AI hữu ích như lớp giải thích bổ sung, nhưng cần validation và review ngôn ngữ.
- Review hiện tại do agent triển khai thực hiện, chưa phải đánh giá độc lập của chuyên gia.

Hình ảnh nên dùng:

- Donut 90% đạt / 10% lỗi nghiêm trọng.
- Một thẻ ví dụ tốt và một thẻ lỗi đã phát hiện.

### Slide 8 — Cross-platform Quality, Testing and Reliability

Mục tiêu: chứng minh hệ thống đã được kiểm tra ở nhiều lớp.

Bằng chứng tích lũy:

- Flutter Web release build đã chạy trên Chromium.
- Android APK đã build, cài và mở trên Android 15/API 35.
- Auth/Firestore production đã kiểm tra đồng bộ hai chiều theo cùng UID.
- Rules đã kiểm owner, UID khác, guest và schema sai.
- Luồng core Web/Android gồm tra, lưu, Flashcard, Quiz, Dashboard và relogin đã chạy.
- OCR thật đã nối tới cả Web và Android; lỗi ảnh/MIME/network/retry có kiểm soát.
- AI UI giữ nguyên từ điển khi provider lỗi hoặc quota hết.

Các mốc test tiêu biểu:

- Core gate: Flutter 33/33, backend 30/30, Rules 7/7.
- OCR gate: Flutter 39/39, backend 41/41, 5/5 điều kiện API thật.
- AI gate: Flutter 44/44, backend/evaluation 53 test, build Web/APK pass.
- Sau mở rộng corpus: backend 54/54 và Flutter 45/45 pass tại thời điểm báo cáo HL-11-01.

Lưu ý khi trình bày:

- Các con số thuộc những gate khác nhau, không cộng lại thành tổng số test duy nhất.
- Phase 12 phải chạy lại full gate trên trạng thái release cuối trước khi chốt slide.

Hình ảnh nên dùng:

- Ma trận Web / Android / Backend / Firebase với trạng thái PASS.
- Một timeline Phase 00–12, tô màu Phase 11 đang thực hiện và Phase 12 chưa mở.

### Slide 9 — Live Demo Plan and Milestone Status

Mục tiêu: cho Hội đồng biết demo sẽ chứng minh điều gì và dự án đang ở đâu.

Kịch bản demo đề xuất:

1. Đăng nhập trên Web.
2. Chọn ảnh chữ Hán in và chạy OCR.
3. Sửa một ký tự hoặc xác nhận kết quả.
4. Tra từ, xem nguồn và lưu từ.
5. Mở Android bằng cùng tài khoản để chứng minh đồng bộ.
6. Học một Flashcard, làm một câu Quiz và xem Dashboard.
7. Yêu cầu AI giải thích; chỉ ra nhãn AI và fallback.
8. Nếu dịch vụ ngoài lỗi, chuyển sang video dự phòng và tiếp tục giải thích kiến trúc.

Trạng thái milestone:

- M1 — Foundation & Dictionary: hoàn thành.
- M2 — Learning Cycle & Progress: hoàn thành.
- M3 — OCR & AI Integration: hoàn thành cục bộ, có giới hạn nghiên cứu được công bố.
- M4 — Public Deployment, Final E2E & Defense Package: đang thực hiện; Phase 12 chưa bắt đầu.

Chuẩn bị demo:

- Tài khoản thử nghiệm không chứa dữ liệu cá nhân thật.
- Ba ảnh demo nhẹ, rõ và đã được phép sử dụng.
- Một video dự phòng 3–6 phút.
- Không mở terminal chứa secret hoặc trang quản trị có thông tin nhạy cảm.

### Slide 10 — Contributions, Limitations and Roadmap

Mục tiêu: kết thúc trung thực, thể hiện năng lực đánh giá và định hướng tiếp theo.

Đóng góp chính:

- Một codebase Flutter chạy Web và Android với luồng học đầy đủ.
- Backend Python tách provider OCR/AI và xác minh Firebase token.
- Corpus SQLite có provenance, manifest và checksum.
- OCR có dataset, ground truth, raw predictions, CER và latency tái lập.
- AI có schema, quota, fallback và rubric thủ công thay vì chỉ demo output đẹp.
- Tài liệu hóa giới hạn và không dùng AI làm dữ liệu canonical.

Giới hạn hiện tại:

- Chưa có dataset camera đủ đại diện và được cấp quyền.
- AI còn 10% lỗi nghiêm trọng trong rubric 30 mẫu.
- Review AI chưa có chuyên gia độc lập.
- Quota AI in-memory chỉ phù hợp demo một process.
- Public backend/Hosting/APK release và full Phase 12 cần được xác nhận lại trước bảo vệ.

Hướng phát triển:

- Thu thập dataset camera đa thiết bị/font/ánh sáng có quyền sử dụng.
- Thêm validation bắt buộc ví dụ phải chứa đúng headword.
- Mời giảng viên/chuyên gia ngôn ngữ review mẫu AI.
- Dùng shared atomic rate limiter khi scale nhiều instance.
- Hoàn thành HTTPS hosting, release signing, E2E cuối và hồ sơ `v1.0.0-mvp`.

Câu kết đề xuất:

“Giá trị của HanLearn không chỉ nằm ở việc dùng OCR và AI, mà ở cách đặt chúng trong một quy trình học có kiểm chứng, có quyền sửa của người dùng và có giới hạn được đo lường rõ ràng.”

## 4. Phương án rút còn 8 slide

Nếu thời lượng chỉ cho phép 8 slide:

- Gộp Slide 2 và Slide 3 thành “Problem, Goals and User Journey”.
- Gộp Slide 9 và Slide 10 thành “Demo, Limitations and Roadmap”.
- Giữ riêng Slide 6 và Slide 7 vì đây là hai phần có kết quả định lượng quan trọng.

Thứ tự 8 slide sau khi gộp:

1. Title.
2. Problem, Goals and User Journey.
3. Architecture and Security.
4. Core Features and Dictionary.
5. OCR Experiment.
6. AI Rubric.
7. Testing and Cross-platform Evidence.
8. Demo, Milestones, Limitations and Roadmap.

## 5. Phân bổ thời gian thuyết trình

Gợi ý cho phần trình bày 10 phút:

| Phần | Thời lượng |
|---|---:|
| Slide 1–2: mở đầu và vấn đề | 1 phút 15 giây |
| Slide 3–5: giải pháp, kiến trúc, chức năng | 2 phút 45 giây |
| Slide 6: OCR | 1 phút 30 giây |
| Slide 7: AI | 1 phút 15 giây |
| Slide 8: kiểm thử | 1 phút |
| Slide 9: demo/milestone | 1 phút |
| Slide 10: giới hạn và kết luận | 1 phút 15 giây |

Nếu demo trực tiếp nằm trong cùng 10 phút, giảm phần nói Slide 3–5 và dành 3 phút cho demo.

## 6. Milestone Rubric

### 6.1. Trạng thái theo milestone

| Milestone | Tiêu chí | Bằng chứng hiện có | Trạng thái tự đánh giá |
|---|---|---|---|
| M1 — Foundation & Dictionary | Kiến trúc, Auth, Rules, từ điển, tra/lưu trên Web và Android | Phase 00–03; production Auth/Firestore; SQLite có nguồn | Đạt |
| M2 — Learning Cycle | Flashcard, Quiz, lịch ôn, Dashboard, persistence và UX | Phase 04–05; Web/Android cùng dữ liệu | Đạt |
| M3 — Intelligent Integration | OCR thật, AI thật, validation, metrics và rubric | Phase 09–10; OCR 200 ảnh; AI 30 mẫu | Đạt có giới hạn |
| M4 — Release & Defense | Public HTTPS, APK release, full E2E, báo cáo, slide, video, không còn P0 | Phase 11 đang làm; Phase 12 chưa mở | Chưa đạt |

### 6.2. Rubric tự chấm nội bộ

Đây là rubric nội bộ để phát hiện thiếu sót, không thay thế rubric chính thức của trường. Tổng trọng số 100 điểm.

| Tiêu chí | Trọng số | Mức hiện tại | Điểm tự đánh giá | Lý do |
|---|---:|---|---:|---|
| Vấn đề, mục tiêu và phạm vi | 8 | Tốt | 8 | Persona, luồng core/MVP và ngoài phạm vi rõ |
| Kiến trúc và lựa chọn công nghệ | 10 | Tốt | 10 | Flutter đa nền tảng, FastAPI, Firebase, provider boundary rõ |
| Chức năng học tập cốt lõi | 15 | Tốt | 14 | Luồng học đầy đủ; cần full release E2E cuối |
| Từ điển và quản trị dữ liệu | 10 | Tốt | 9 | 12.000 mục, provenance/checksum; cần review ngôn ngữ độc lập sâu hơn |
| Phương pháp và thực nghiệm OCR | 15 | Khá | 11 | Dataset/metrics tái lập; thiếu dữ liệu camera đại diện |
| Tích hợp và đánh giá AI | 12 | Khá | 10 | Schema/quota/fallback/rubric tốt; còn 3 lỗi nghiêm trọng và thiếu expert review |
| Web/Android và trải nghiệm người dùng | 10 | Tốt | 9 | Cùng codebase, build/test cả hai; cần smoke release public cuối |
| Kiểm thử, bảo mật và độ tin cậy | 10 | Tốt | 9 | Nhiều lớp test, Rules/secret audit; Phase 12 chưa chạy |
| Deployment và release readiness | 7 | Đang làm | 2 | Public backend/Hosting/APK release chưa được xác nhận hoàn tất |
| Trình bày, demo và phản biện | 3 | Đang chuẩn bị | 1 | Có outline và evidence; slide/video/demo cuối chưa nghiệm thu |
| **Tổng** | **100** |  | **83/100** | Bản tự đánh giá trước Phase 12 |

Không nên nâng điểm tự đánh giá chỉ bằng cách chỉnh nội dung slide. Điểm chỉ được cập nhật khi có evidence mới, đặc biệt ở deployment, camera dataset, review độc lập và full release E2E.

### 6.3. Điều kiện nâng milestone M4 lên “Đạt”

- Backend HTTPS public hoạt động và CORS chỉ cho origin hợp lệ.
- Flutter Web được deploy và smoke test trên URL công khai.
- APK release có cấu hình endpoint HTTPS, cài/chạy được và trạng thái signing được ghi rõ.
- Full E2E Web/Android chạy trên đúng artifact cuối.
- Firebase Rules, secret, quota và logging được audit lại.
- OCR được kiểm tra thêm trên dữ liệu camera có quyền dùng hoặc giới hạn được Hội đồng chấp nhận rõ.
- Báo cáo, slide, video, README và changelog thống nhất phiên bản/số liệu.
- Không còn lỗi P0; mọi P1 còn lại có workaround và được công bố.

## 7. Checklist chất lượng slide

- [ ] Tổng số slide nằm trong khoảng 8–10.
- [ ] Font tối thiểu 24 pt cho nội dung chính; bảng không quá dày chữ.
- [ ] Mỗi slide có một headline mang tính kết luận, không chỉ là tên chủ đề.
- [ ] Sơ đồ kiến trúc có chú thích Firebase token và secret boundary.
- [ ] Biểu đồ OCR ghi rõ “synthetic dataset”.
- [ ] Biểu đồ AI hiển thị cả 90% đạt và 10% lỗi nghiêm trọng.
- [ ] Ảnh giao diện lấy từ đúng bản build hiện hành và không lộ dữ liệu cá nhân.
- [ ] Không hiển thị code, terminal, API key, token hoặc `.env`.
- [ ] Các con số test ghi rõ thuộc gate nào và ngày nào.
- [ ] Trạng thái Phase 11/12 và release được cập nhật sát ngày bảo vệ.
- [ ] Có slide hoặc phần nói về giới hạn và hướng phát triển.
- [ ] Có video demo dự phòng nếu mạng, Firebase, OCR hoặc Gemini gặp lỗi.

## 8. Câu hỏi phản biện dự kiến

### Vì sao dùng Flutter cho cả Web và Android?

Một codebase giúp tái sử dụng UI và logic học tập, giảm sai khác hành vi giữa hai nền tảng. Dự án vẫn kiểm tra build/runtime riêng cho Web và Android thay vì xem một target đại diện cho cả hai.

### Vì sao từ điển đặt trong SQLite backend thay vì Firestore?

Corpus là dữ liệu read-only, cần tìm kiếm tái lập, có manifest/checksum và không phụ thuộc UID. Firestore phù hợp hơn cho dữ liệu cá nhân như saved words, lịch ôn và quiz.

### CER bằng 0 có nghĩa OCR hoàn hảo không?

Không. CER 0 chỉ đúng trên tập synthetic 200 ảnh với font/layout kiểm soát và là dấu hiệu ceiling effect. Dự án chưa suy diễn kết quả này sang ảnh camera thực tế.

### Vì sao vẫn dùng AI khi có 3 lỗi nghiêm trọng?

AI chỉ là lớp giải thích tham khảo, có nhãn và fallback; dữ liệu từ điển vẫn là canonical. Rubric giúp nhận diện giới hạn thực tế và định hướng validation/review tiếp theo.

### Làm sao bảo vệ dữ liệu người dùng?

Firebase Auth cấp danh tính, Firestore Rules khóa dữ liệu theo UID, backend xác minh ID token và không đưa API key vào client. Ảnh không được lưu dài hạn mặc định.

### Điểm mới của đề tài là gì?

Điểm chính là tích hợp OCR và AI vào một vòng học đa nền tảng có human-in-the-loop, canonical data, kiểm thử định lượng và công bố lỗi/giới hạn; không chỉ gọi API rồi hiển thị kết quả.

### Nếu Gemini hoặc OCR không hoạt động khi demo thì sao?

Core Dictionary/Learning vẫn hoạt động; UI hiển thị lỗi có kiểm soát và cho retry. Video dự phòng cùng artifact/bằng chứng test được dùng để chứng minh luồng đã chạy thật.

## 9. Nguồn bằng chứng cần đối chiếu khi dựng slide

- `plan.md`: roadmap, trạng thái phase và Definition of Done.
- `docs/requirements/product-requirements.md`: vấn đề, persona, phạm vi và yêu cầu.
- `docs/architecture/`: kiến trúc, dữ liệu, corpus và quyết định AI.
- `docs/testing/phase-11-dictionary-expansion.md`: corpus 12.000 mục.
- `docs/testing/ocr-experiment-report.md`: bảng CER/latency và giới hạn synthetic.
- `docs/testing/phase-09-gate.md`: gate tích hợp OCR Web/Android.
- `docs/testing/ai-rubric-report.md`: rubric 30 mẫu và ba lỗi nghiêm trọng.
- `docs/testing/phase-10-gate.md`: quota, fallback, secret và build gate AI.
- `docs/testing/test-report-core.md`: E2E, Rules và defect core.
- `docs/release/core-release-notes.md`: trạng thái phiên bản và giới hạn release.

## 10. Việc phải cập nhật trước ngày bảo vệ

- Thay ảnh placeholder bằng screenshot Web/Android từ build cuối.
- Cập nhật URL Hosting, URL backend và trạng thái APK sau khi deploy thật.
- Chạy Phase 12 rồi thay các số test/gate bằng kết quả release cuối.
- Chốt phiên bản duy nhất trên Web, APK, backend, README, slide và video.
- Nếu chưa có dataset camera, giữ nguyên giới hạn và không thêm tuyên bố về độ chính xác thực tế.
- Nếu có expert review AI, ghi rõ người đánh giá, cỡ mẫu, rubric và kết quả mới.
- Đối chiếu rubric chính thức của trường; ánh xạ từng tiêu chí sang slide/evidence tương ứng.
