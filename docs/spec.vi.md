# Hirelog — Đặc tả v1

> Trạng thái: **Bản nháp chờ duyệt** · Ngày: 2026-12-13 · Bản tiếng Anh: [spec.en.md](spec.en.md)
> Tài liệu gốc: [requirements.md](../requirements.md), [rules.md](../rules.md), [pull_request_template.md](../pull_request_template.md)

---

## 1. Sản phẩm

**Hirelog** là ứng dụng theo dõi việc ứng tuyển, có nhiều người dùng. Người tìm việc dán link tin tuyển dụng, Hirelog lưu đơn ứng tuyển ngay lập tức. Sau đó app tự điền thông tin ở background (tiêu đề, công ty, JD, hình thức làm việc, lương…) nhờ API công khai của các ATS và LLM. Người dùng theo dõi từng đơn qua các trạng thái (dạng bảng và Kanban), ghi lại các vòng phỏng vấn, người liên hệ và công ty, tìm kiếm mọi thứ, và xuất danh sách đã lọc ra CSV/PDF.

**Người dùng:** cá nhân đang tìm việc. Mỗi người **chỉ thấy dữ liệu của mình**.

**Điều quan trọng nhất:** dán một URL là có ngay một đơn ứng tuyển đúng và đủ thông tin, gần như không phải gõ tay.

### 1.1 Trong phạm vi v1

| Mảng | Bao gồm |
|---|---|
| Xác thực | Email/password (generator authentication của Rails 8) + Google OAuth; quên mật khẩu; xoá tài khoản; export toàn bộ dữ liệu |
| Đơn ứng tuyển | CRUD, dán URL để tự import, các trạng thái có lưu lịch sử, bộ lọc, phát hiện URL trùng |
| Kanban | Kéo-thả giữa các trạng thái, áp dụng bộ lọc đang chọn |
| Vòng phỏng vấn | CRUD theo từng đơn, người phỏng vấn liên kết với Contact, ghi chú và feedback |
| Công ty | Riêng từng user, tự tạo hoặc tự khớp khi import job, có rating và ghi chú |
| Người liên hệ | Contact dùng lại được (HR, người giới thiệu, người phỏng vấn), liên kết với đơn và vòng phỏng vấn |
| Tìm kiếm | Full-text bằng PostgreSQL trên tiêu đề, công ty, JD, ghi chú; đặt sau một search service đổi được |
| Export | CSV và PDF của **danh sách đang lọc**; PDF có chi tiết các vòng phỏng vấn |
| Dashboard | Số đơn theo trạng thái, tỷ lệ thành công phỏng vấn, tổng số offer, các buổi phỏng vấn sắp tới |
| LLM | Mỗi user tự nhập Claude API key (được mã hoá), tự đặt giới hạn mỗi ngày, có nhật ký sử dụng |
| Giao diện | Tiếng Anh + tiếng Việt (user tự chọn), sáng/tối, DaisyUI + Tailwind + Font Awesome |
| Vận hành | Chạy local; CI bằng GitHub Actions (Mission Control – Jobs làm cùng lúc deploy) |

### 1.2 Ngoài phạm vi v1 (ứng viên cho v2)

- Nhắc lịch phỏng vấn (email hoặc `.ics`). v1 chỉ có mục "Phỏng vấn sắp tới" trên dashboard.
- Browser extension hoặc bookmarklet để import LinkedIn đầy đủ.
- Trang admin, các vai trò khác, admin đặt giới hạn cho từng user (dùng Rails console thay thế).
- Cơ sở dữ liệu công ty dùng chung.
- Elasticsearch (search service đã được thiết kế để thay vào sau).
- Deploy production (Kamal 2 + Cloudflare, lên plan riêng).
- Tuỳ chỉnh cột Kanban, trạng thái tự định nghĩa.
- Kiếm tiền.

---

## 2. Tech stack (đã kiểm tra phiên bản ngày 2026-12-13)

| Tầng | Lựa chọn | Phiên bản |
|---|---|---|
| Ngôn ngữ | Ruby | **4.0.10** (stable mới nhất; 4.1 mới là preview). Tối thiểu: `>= 4.0.10` |
| Framework | Ruby on Rails | **8.1.4.1** |
| Database | PostgreSQL | **19.0** (mới nhất), chạy local bằng Docker (`postgres:19-alpine`) |
| Background job | Solid Queue (mặc định Rails 8) | 1.7.2 |
| Cache / Cable | Solid Cache / Solid Cable (mặc định Rails 8) | mới nhất |
| Frontend | Hotwire Turbo + Stimulus, Importmap | mặc định Rails 8.1 |
| CSS | Tailwind CSS qua `tailwindcss-rails` | Tailwind 4.3.x / gem 4.7.0 |
| UI kit | DaisyUI | **5.8.3** |
| Icon | Font Awesome Free | **7.3.1** |
| Kéo-thả | SortableJS (bọc trong Stimulus controller) | 1.15.7 |
| Tìm kiếm | `pg_search` (tsvector + GIN) | 2.4.0 |
| OAuth | `omniauth-google-oauth2` | 1.2.3 |
| LLM | Gem chính thức `anthropic`, model **Claude Haiku 5.5** (`claude-haiku-5-5`) | 2.20.0 |
| PDF | Prawn (+ prawn-table) | 2.5.0 |
| UI quản lý job | `mission_control-jobs` | 1.3.1 |
| Test | RSpec, FactoryBot, Shoulda Matchers, Capybara, WebMock + VCR | rspec-rails 8.1.0 |
| Chất lượng code | RuboCop (rails-omakase), Brakeman, bundler-audit | mới nhất |
| Deploy (sau này) | Kamal 2 | 2.12.0 |

> `rules.md` đang ghi "Use Ruby 3.x syntax". Sẽ sửa thành **"Use Ruby >= 4.0.10 syntax"**.
>
> **Chính sách phiên bản (đã chốt):** ghim mọi phiên bản. Nâng cấp major/minor (ví dụ DaisyUI 6, Rails 8.2) làm có chủ đích trong một PR riêng, không trộn với PR tính năng.

---

## 3. Các luồng chính

### 3.1 Người dùng mới
1. Vào trang đăng nhập, đăng ký bằng email/password hoặc Google.
2. Thấy dashboard trống, có một ô lớn **"Dán link job"** và gợi ý thêm Claude API key trong Settings.
3. Dán một link Greenhouse. Dù chưa có key, đơn vẫn được tạo và điền thông tin từ API công khai của ATS. **Đây là khoảnh khắc "aha".**

### 3.2 Dán URL (luồng chính)
1. User dán URL vào ô nhập chung (trên header) hoặc trang "Tạo đơn mới".
2. Server chuẩn hoá URL (bỏ tham số tracking) và kiểm tra trùng **trong dữ liệu của user này**. Nếu trùng thì chuyển đến đơn cũ kèm cảnh báo, không tạo mới.
3. Tạo `Application` với `source_url`, trạng thái `wishlist`, `extraction_status: pending`, rồi chuyển đến trang chi tiết đơn (hoặc chèn thêm thẻ vào danh sách/Kanban).
4. `JobExtractionJob` chạy trên Solid Queue:
   1. **ATS adapter** (không cần key): API JSON công khai của Greenhouse, Lever và dữ liệu có sẵn trong trang job của Ashby.
   2. Nếu không phải các ATS trên: **tải HTML** (có chống SSRF) và đọc JSON-LD `JobPosting` nếu có.
   3. Nếu user có key và còn lượt trong ngày: gửi nội dung trang cho **Claude Haiku 5.5** khi ATS/JSON-LD còn thiếu trường nào đó, dùng tool use/structured output để chuẩn hoá các trường. Dữ liệu từ ATS/JSON-LD được gửi kèm làm gợi ý.
   4. Tìm hoặc tạo `Company` (theo tên đã chuẩn hoá hoặc domain website), rồi ghi dữ liệu. **Không** ghi đè những trường user đã tự sửa.
5. Trang tự cập nhật qua Turbo Stream broadcast. Badge hiện **Đang xử lý → Xong**, **Cần xem lại** (lấy được một phần) hoặc **Thất bại** (kèm lý do và nút "Thử lại").
6. **LinkedIn (v1: dán tay):** server lấy được gì thì lưu nấy (thường là tiêu đề và công ty) và đánh dấu đơn "Cần xem lại". User copy nội dung JD từ LinkedIn rồi dán vào ô **"Dán mô tả công việc"**. Nếu user có key và còn lượt, đoạn text này được đưa qua cùng bộ trích xuất LLM để điền nốt các trường. Nếu không, đoạn text chỉ được lưu làm mô tả. Ô "Dán JD" này dùng được cho mọi đơn, không chỉ LinkedIn.
7. **Trang không đọc được (bị chặn hoặc chỉ hiện nội dung bằng JavaScript):** bộ trích xuất phát hiện các trường hợp này (HTTP 401/403/429, trang captcha/chống bot, hoặc gần như không còn text sau khi bỏ script). Đơn được chuyển `needs_review` kèm lý do cụ thể, ví dụ *"Không đọc được trang này tự động (bị chặn / cần JavaScript). Vui lòng dán mô tả công việc bằng tay."* Thông báo hiện dưới dạng flash qua Turbo Stream và badge trên thẻ; bấm vào thì mở ngay ô **"Dán mô tả công việc"**. Có bộ lọc "Cần import tay" để tìm lại các đơn này.
8. **Ngôn ngữ của dữ liệu job:** mọi dữ liệu job được parse (tiêu đề, mô tả, các trường) đều lưu **bằng tiếng Anh**. LLM được yêu cầu trả về tiếng Anh, và nội dung JD **không bao giờ được dịch**. Chỉ giao diện (nhãn, nút, tên enum) là song ngữ.

### 3.3 Theo dõi tiến độ
- **Dạng bảng:** sắp xếp và lọc được; lọc theo trạng thái, công ty, loại hợp đồng, hình thức làm việc, nguồn, khoảng ngày.
- **Dạng Kanban:** các cột `Wishlist · Applied · Screening · Interviewing · Offer · Accepted · Closed`. Thả thẻ vào **Closed** thì app hỏi chọn `Rejected / Withdrawn / Ghosted`. Mỗi lần kéo sẽ gửi PATCH cập nhật trạng thái và ghi một `StatusChange`.
- **Lọc theo ngày:** mặc định là **30 ngày gần nhất**. User chọn mốc tính:
  - **Ngày ứng tuyển** (mặc định): `COALESCE(applied_at, created_at)`
  - **Hoạt động gần nhất**: `last_activity_at` (cập nhật khi đổi trạng thái, thêm vòng phỏng vấn hoặc sửa đơn)
  - Bảng, Kanban và export đều dùng chung bộ lọc này.

### 3.4 Vòng phỏng vấn
Từ trang chi tiết đơn, user thêm các vòng: tên hoặc số thứ tự, ngày giờ, loại, người phỏng vấn (là Contact), ghi chú/feedback, kết quả. Dashboard liệt kê các vòng sắp tới.

### 3.5 Tìm kiếm
Ô tìm kiếm chung tìm trên tiêu đề, tên công ty, JD và ghi chú (pg_search, có xếp hạng) và kết hợp được với bộ lọc.

### 3.6 Export
"Export CSV" hoặc "Export PDF" xuất **đúng danh sách đang lọc** (mặc định 30 ngày; chọn "Tất cả" thì xuất hết). PDF là bảng các đơn, dưới mỗi đơn là các vòng phỏng vấn. **Mọi export đều chạy bằng background job**: UI hiện "Đang chuẩn bị…", khi xong thì thành link tải. File bị xoá sau 24 giờ. CSV không có mô tả công việc vì quá dài cho một ô bảng tính.

### 3.7 Settings
Ngôn ngữ (EN/VI), giao diện (sáng/tối/theo hệ thống), Claude API key (hiện dạng che, ví dụ `sk-ant-…abcd`), giới hạn LLM mỗi ngày (mặc định 50), số lượt đã dùng hôm nay, **Export toàn bộ dữ liệu** (file zip JSON/CSV), **Xoá tài khoản**.

---

## 4. Mô hình dữ liệu

Mọi bảng thuộc về user đều có `user_id` (khoá ngoại, có index). Mọi truy vấn đều đi qua `Current.user`.

| Entity | Trường chính | Ghi chú |
|---|---|---|
| **User** | email (unique, citext), password_digest, name, locale (`en`/`vi`), theme, `anthropic_api_key` (**mã hoá**), `llm_daily_limit` (int, mặc định 50) | has_many sessions, identities, applications, companies, contacts |
| **Session** | user_id, ip_address, user_agent | Từ generator auth của Rails 8 |
| **Identity** | user_id, provider, uid (unique theo provider) | Liên kết OAuth; đăng nhập Google với email trùng user có sẵn thì gắn vào tài khoản đó |
| **Company** | user_id, name, normalized_name, website, domain, location, company_type (`direct`/`staffing_agency`), rating (1–5), notes | unique `[user_id, normalized_name]`; cũng khớp theo `[user_id, domain]` |
| **Application** | user_id, company_id, title, source_url, normalized_url, linkedin_url, official_url, description (Markdown), status, location_type (`remote/hybrid/onsite`), employment_type (`full_time/contract/contract_to_hire`), source (`linkedin/company_site/referral/job_board/other`), applied_at, salary_min, salary_max, salary_currency, salary_period, asked_referral (bool), reached_out (bool), notes (Markdown), extraction_status (`pending/processing/done/needs_review/failed`), extraction_error, user_edited_fields (jsonb), last_activity_at, searchable (tsvector) | unique `[user_id, normalized_url]` khi có URL; index `[user_id, status]`, `[user_id, applied_at]`, `[user_id, last_activity_at]`, GIN trên searchable |
| **StatusChange** | application_id, from_status, to_status, changed_at | Lịch sử không sửa được; dùng để thống kê |
| **InterviewRound** | application_id, name, position, scheduled_at, interview_type (`phone_screen/technical/behavioral/culture_fit/system_design/hiring_manager/other`), outcome (`pending/passed/failed`), notes (Markdown) | |
| **Contact** | user_id, company_id (không bắt buộc), name, linkedin_url, email, role (`hr/recruiter/referrer/interviewer/other`), notes | |
| **ApplicationContact** | application_id, contact_id, role (`hr/referrer`) | Bảng nối; unique `[application_id, contact_id, role]` |
| **InterviewRoundContact** | interview_round_id, contact_id | Bảng nối (người phỏng vấn) |
| **LlmUsage** | user_id, application_id, model, input_tokens, output_tokens, success (bool), error, created_at | Giới hạn ngày = số bản ghi trong hôm nay (theo múi giờ của user) |
| **Export** | user_id, format (`csv/pdf/full`), filters (jsonb), status, file (Active Storage) | Dùng cho export chạy nền |

**Trạng thái:** `wishlist, applied, screening, interviewing, offer, accepted, rejected, withdrawn, ghosted` (Rails enum lưu bằng cột string, dễ thêm sau này).

**Định nghĩa các chỉ số**
- Số đơn theo trạng thái: đếm theo trạng thái hiện tại, trong phạm vi bộ lọc (trên dashboard: khoảng thời gian, mặc định là tất cả).
- **Tỷ lệ thành công phỏng vấn** = trong các đơn có ít nhất 1 vòng phỏng vấn, tỷ lệ đơn từng đạt `offer` hoặc `accepted`.
- Tổng số offer = số đơn từng đạt `offer` hoặc `accepted` (tính từ StatusChange).
- Chỉ số thời gian phản hồi (đã sẵn sàng cho v1.1): thời gian từ `applied` đến trạng thái kế tiếp, tính từ StatusChange.

---

## 5. Kiến trúc

- **Monolith:** Rails 8.1 render HTML phía server với Turbo (Drive/Frames/Streams). Chỉ dùng Stimulus khi cần (kéo-thả Kanban, đổi theme, tự submit bộ lọc, dán link).
- **Business logic:** controller mỏng. Logic nằm trong model, concern (`Searchable`, `TracksStatusHistory`, `UserOwned`) và service object theo command pattern (`.call`):
  - `Applications::CreateFromUrl`
  - `JobExtraction::Run`
  - `JobExtraction::Adapters::{Greenhouse,Ashby,Lever,JsonLd,Generic}`
  - `JobExtraction::LlmExtractor`
  - `Companies::FindOrCreate`
  - `Search::Applications` (interface adapter; hiện là PostgreSQL, sau có thể là Elasticsearch)
  - `Exports::Csv`, `Exports::Pdf`, `Exports::FullData`
  - `Analytics::Dashboard`
  - `Accounts::Destroy`
- **Tải trang web:** `SafeFetcher` phân giải DNS, chặn IP private/loopback/link-local/metadata (gồm `169.254.169.254`), chỉ cho http/https, kiểm tra lại mỗi lần redirect (tối đa 3 lần), timeout 10 giây, response tối đa 2 MB, dùng User-Agent chung chung.
- **Real-time:** Turbo Streams qua Solid Cable để cập nhật trạng thái trích xuất. Không polling.
- **Đa ngôn ngữ:** mọi chuỗi đều qua `t(...)`; file `config/locales/{en,vi}`; ngôn ngữ lấy từ setting của user (mặc định theo `Accept-Language` của trình duyệt).

### 5.1 Background job (Solid Queue)

| Job | Kích hoạt khi | Retry | Idempotency | Khi thất bại |
|---|---|---|---|---|
| `JobExtractionJob` | Tạo đơn từ URL / bấm "Thử lại" | 3 lần, backoff tăng dần khi lỗi mạng/5xx/429; không retry khi lỗi 4xx hoặc key sai | Bỏ qua nếu đã `done`; không ghi đè trường user đã sửa | Chuyển `failed` và hiện lý do; đơn vẫn dùng bình thường |
| `ExportJob` | Mọi export CSV/PDF và export toàn bộ dữ liệu | 2 lần | Theo bản ghi Export | Đánh dấu export thất bại, báo trên UI |
| `AccountDestroyJob` | Xoá tài khoản | 3 lần | Chạy lại an toàn | Ghi log |

### 5.2 LLM (Claude)

- **Key:** của từng user, lưu bằng Active Record Encryption, không ghi log (filter_parameters), hiện dạng che. Khi lưu key, app gọi thử một lần với chi phí thấp để kiểm tra.
- **Model:** `claude-haiku-5-5`, structured output (JSON Schema). Nội dung đầu vào được cắt cho vừa ngân sách token.
- **Ngôn ngữ đầu ra:** luôn là tiếng Anh, bất kể user chọn giao diện ngôn ngữ nào. Không dịch nội dung JD.
- **Đầu vào:** nội dung trang tải về, hoặc đoạn JD user dán tay (dùng chung bộ trích xuất).
- **Giới hạn:** số `LlmUsage` hôm nay ≥ `llm_daily_limit` thì bỏ qua LLM, chỉ dùng ATS/JSON-LD. Nếu vẫn thiếu tiêu đề, công ty hoặc mô tả thì đơn chuyển `needs_review` với lý do "Đã hết lượt hôm nay". Lần gọi lỗi không tốn phí thì không tính lượt.
- **Chưa có key:** xử lý giống trên. Greenhouse, Ashby và Lever vẫn lấy được dữ liệu.
- **Lỗi:** key sai thì chuyển `failed` và nhắc user sửa trong Settings. Lỗi 429/5xx thì retry. Các lỗi này không ảnh hưởng đến đơn đã có đủ tiêu đề, công ty và mô tả.
- **Chống prompt injection:** nội dung trang chỉ được coi là dữ liệu. Kết quả của LLM được kiểm tra theo schema và enum trước khi lưu.

---

## 6. Yêu cầu phi chức năng

- **Hiệu năng:** dưới 2 giây cho thao tác cơ bản; không có N+1 (`strict_loading` ở dev/test + Bullet); index như mục 4; bulk insert khi có thể; fragment cache cho các thẻ trên dashboard.
- **Bảo mật:** xem **mục 6.1** (kiểm tra đầu vào, SQL/XSS/prompt injection, SSRF, CSV injection, phân quyền truy cập, rate limit).
- **Quyền riêng tư:** app lưu PII của người khác (tên, LinkedIn của recruiter). Xoá tài khoản là xoá cứng toàn bộ dữ liệu; user export được toàn bộ dữ liệu.
- **Accessibility:** HTML đúng ngữ nghĩa; Kanban có phương án dùng bàn phím (dropdown đổi trạng thái trên mỗi thẻ); độ tương phản đủ ở cả hai theme.
- **Đa ngôn ngữ:** giao diện EN + VI ngay khi ra mắt. Dữ liệu job (JD, tiêu đề, nội dung parse về) chỉ có tiếng Anh, không dịch.
- **Quy mô:** v1 chạy một máy là đủ. Vẫn mở rộng ngang được vì app stateless, Solid Queue/Cache/Cable đều nằm trong PostgreSQL.

### 6.1 Kiểm tra đầu vào và chống injection (đã chốt: bắt buộc ở mọi milestone)

**Nguyên tắc:** mọi đầu vào đều không đáng tin. Gồm: trường trong form, URL được dán, đoạn JD dán tay, trang web tải về, response của ATS API và output của LLM. Kiểm tra khi nhận vào, lưu dưới dạng dữ liệu thuần, escape khi hiển thị.

| Mối đe doạ | Cách phòng thủ |
|---|---|
| **SQL injection** | Chỉ dùng Active Record / Arel với tham số bind. Cấm nối input vào chuỗi SQL (`where("x = #{...}")` bị cấm). `pg_search` dùng tham số bind. Tham số sort/filter được kiểm tra theo allowlist (tên cột, giá trị enum). Brakeman chạy trong CI. |
| **XSS / chèn JavaScript** | ERB tự escape ở mọi nơi. Cấm dùng `html_safe` / `raw` với nội dung của user hoặc nội dung tải về. Markdown (JD, ghi chú) được render với raw HTML bị tắt, sau đó lọc qua allowlist chặt của Rails sanitizer. **Content Security Policy** chặt (không có inline script, dùng nonce cho importmap). Các trường link (`source_url`, `linkedin_url`, `website`…) chỉ nhận `http`/`https`, nên `javascript:` và `data:` bị từ chối. Link ra ngoài mở với `rel="noopener noreferrer nofollow"`. |
| **HTML từ trang tải về** | Không bao giờ lưu hoặc hiển thị HTML tải về dưới dạng HTML. Nội dung được chuyển thành plain text (bỏ script, style, iframe, comment và các thuộc tính) trước khi đưa cho LLM hoặc lưu vào DB. |
| **Prompt injection** (từ trang tải về hoặc JD dán tay) | Không thể lọc prompt injection chắc chắn 100%, nên thiết kế để nó **không gây hại được**: (1) system prompt và nội dung trang được tách biệt hoàn toàn; nội dung trang được bọc trong dấu phân cách và ghi rõ chỉ là dữ liệu; (2) LLM **không có tool nào gây tác động**, chỉ trả về đúng một object "các trường của job"; (3) output được kiểm tra theo schema: enum phải nằm trong allowlist, giới hạn độ dài, URL được kiểm tra lại, số được kiểm tra khoảng giá trị, mọi HTML bị loại bỏ; (4) output không hợp lệ thì đánh dấu `needs_review`, không lưu mù quáng; (5) các câu injection phổ biến ("ignore previous instructions"…) bị gắn cờ và đơn chuyển `needs_review`. API key của user và dữ liệu của user khác không bao giờ xuất hiện trong prompt. |
| **SSRF** | `SafeFetcher` (mục 5): chỉ http/https, phân giải DNS và chặn IP private/loopback/link-local/metadata, kiểm tra lại mỗi lần redirect, có giới hạn timeout và kích thước. |
| **CSV / formula injection** (khi export) | Ô bắt đầu bằng `=`, `+`, `-`, `@`, tab hoặc xuống dòng được thêm `'` ở đầu trước khi ghi CSV. |
| **Mass assignment** | Strong parameters với danh sách `permit` rõ ràng. Không bao giờ nhận `user_id` từ params; luôn gán từ `Current.user`. |
| **Truy cập trái phép (IDOR)** | Mọi truy vấn đều đi qua `Current.user.applications.find(...)` v.v. Request spec kiểm tra rằng truy cập bản ghi của user khác trả về 404. |
| **CSRF / session** | Bật CSRF protection của Rails, cookie secure + HttpOnly + SameSite, reset session khi đăng nhập. |
| **Lạm dụng / brute force** | `rate_limit` của Rails 8 cho đăng nhập, đăng ký, quên mật khẩu, gửi URL và trích xuất JD dán tay. Giới hạn độ dài đầu vào (ví dụ URL ≤ 2.048 ký tự, JD dán tay ≤ 100 KB). |
| **Bí mật** | API key mã hoá bằng AR Encryption, hiện dạng che trên UI, lọc khỏi log và thông báo lỗi (`filter_parameters`). |
| **Thư viện phụ thuộc** | `bundler-audit`, `importmap audit` và Brakeman trong CI; ghim phiên bản (R9). |

**Test:** security spec là một phần của tiêu chí hoàn thành. Bao gồm: payload XSS ở mọi trường text và Markdown, URL `javascript:`, chuỗi tìm kiếm giống SQL, ô CSV chứa công thức, các đích SSRF (`127.0.0.1`, `169.254.169.254`, `localhost`, dải IP private, redirect về IP private), truy cập chéo giữa các user, và một trang fixture chứa prompt injection mà output vẫn phải qua được kiểm tra schema.

## 7. Theo dõi khi chạy (v1)

- Mission Control – Jobs tại `/jobs` (có giới hạn truy cập): làm cùng lúc deploy. Ở dev, job chạy ngay trong web server, không qua Solid Queue, nên trang này không có gì để hiện.
- Bảng `LlmUsage`: số token và thành công/thất bại của từng user, hiện trong Settings.
- Log có cấu trúc của Rails; lỗi trích xuất được ghi kèm adapter và lý do.
- Error tracking/APM (ví dụ Sentry) để đến khi deploy.

## 8. Môi trường và quy trình giao hàng

- **Hiện tại:** chỉ chạy local (`bin/dev`, PostgreSQL 19 chạy bằng Docker qua `postgres:19-alpine`).
- **Sau này (plan riêng):** Kamal 2. Đề xuất **AWS Lightsail (~$12/tháng) + Cloudflare Free (DNS/SSL/Tunnel) + R2 cho export và backup**, có lộ trình chuyển lên EC2 + RDS. Đã cân nhắc Cloudflare Containers nhưng không chọn (instance hay ngủ, không có Postgres managed, Solid Queue cần worker chạy liên tục, không hỗ trợ Kamal).
- **CI:** GitHub Actions chạy RuboCop, Brakeman, bundler-audit và RSpec (gồm system test).
- **Quy trình:** mỗi milestone một PR (hoặc nhỏ hơn), dùng `pull_request_template.md` (đã xoá dòng Jira).

### Milestone
1. **Nền tảng + Xác thực:** `rails new`, cài stack, layout/theme/i18n, đăng nhập bằng email và Google, Settings, CI.
2. **CRUD chính:** Company, Contact, Application, Interview round, lịch sử trạng thái, bộ lọc (gồm mặc định 30 ngày và chọn mốc ngày).
3. **Dán URL + trích xuất:** SafeFetcher, ATS adapter, JSON-LD, Claude extractor, giới hạn lượt, cập nhật bằng Turbo Stream, phát hiện trùng.
4. **Kanban:** kéo-thả, cột Closed, ghi lịch sử.
5. **Tìm kiếm:** pg_search đặt sau `Search::Applications`.
6. **Export + Dashboard:** CSV/PDF danh sách đang lọc, thống kê, phỏng vấn sắp tới, export toàn bộ dữ liệu, xoá tài khoản.

## 9. Test và tiêu chí hoàn thành

- RSpec cho model, service, request và job (cả happy path và sad path), theo quy ước trong `rules.md`.
- System test (Capybara) cho: đăng ký/đăng nhập (email + Google giả lập), dán URL → đơn được điền thông tin, kéo-thả Kanban, lọc, export.
- Mọi lời gọi HTTP bên ngoài và LLM đều được ghi lại bằng VCR/WebMock. Không gọi thật khi chạy test.
- Không đặt % coverage bắt buộc, nhưng mọi service object đều phải có test.
- Security spec theo mục 6.1 cho mọi đầu vào mà milestone thêm vào.
- Một milestone được coi là **xong** khi CI xanh, cả hai ngôn ngữ không thiếu key (`i18n-tasks`), không có cảnh báo N+1, và PR template được điền đủ (gồm performance checklist).

---

## 10. Các giả định (ASSUMPTION)

| # | Giả định |
|---|---|
| A1 | Làm lại từ `rails new`. Chỉ giữ `rules.md`, `requirements.md`, `pull_request_template.md` và `company_list.csv` (chỉ để tham khảo). |
| A2 | v1 không import `company_list.csv`. File chỉ dùng để chọn những trường cần lưu. |
| A3 | URL trùng (cùng user, đã chuẩn hoá) → cảnh báo và mở đơn cũ, không tạo mới. |
| A4 | Đơn tạo từ URL bắt đầu ở trạng thái `wishlist`; user tự chuyển sang `applied` (khi đó `applied_at` được gán nếu đang trống). |
| A5 | Dùng `extraction_status` riêng, không trộn với trạng thái ứng tuyển. |
| A6 | Việc trích xuất không bao giờ ghi đè trường user đã tự sửa. |
| A7 | Đăng nhập Google với email trùng tài khoản có sẵn thì gắn vào tài khoản đó. |
| A8 | v1 chỉ có vai trò `user`, không có giao diện admin. |
| A9 | Company và Contact là dữ liệu riêng của từng user. |
| A10 | JD và ghi chú lưu dạng Markdown (render an toàn), không dùng Action Text. |
| A11 | Giới hạn LLM reset lúc nửa đêm theo múi giờ của user (mặc định theo trình duyệt). |
| A12 | Deploy bằng Kamal 2 → AWS Lightsail, Cloudflare đứng trước. Sẽ chốt trong plan deploy riêng. |
| A13 | **Đã chốt:** `rules.md` sẽ được sửa từ "Ruby 3.x syntax" thành "Ruby >= 4.0.10 syntax". |
| A14 | Dùng Importmap (không build bằng Node); DaisyUI và Font Awesome nạp qua plugin Tailwind hoặc file vendor. |
| A15 | **Đã chốt:** mọi export (CSV, PDF, toàn bộ dữ liệu) luôn chạy bằng background job. |
| A16 | Ô "Dán mô tả công việc" dùng được cho mọi đơn; nếu có key và còn lượt, đoạn text dán vào được đưa qua bộ trích xuất LLM. |
| A17 | **Đã chốt:** dữ liệu job parse về chỉ lưu tiếng Anh; JD không bao giờ được dịch. Chỉ giao diện là song ngữ. |

## 11. Rủi ro và điểm chưa rõ

| # | Rủi ro | Cách giảm thiểu |
|---|---|---|
| R1 | **LinkedIn** chặn server tải trang, dữ liệu thường thiếu. | **Đã chốt:** v1 dán tay nội dung JD (có thể cho LLM trích xuất); browser extension có thể làm ở v2. |
| R2 | HTML và API của các ATS/job board có thể đổi bất cứ lúc nào. | **Đã chốt:** adapter pattern, fixture ghi sẵn, LLM làm fallback, UI báo lỗi rõ ràng. |
| R3 | **Độ chính xác của LLM** (sai enum, bịa mức lương). | **Đã chốt:** kiểm tra theo schema/enum, gửi dữ liệu ATS làm gợi ý, user xem lại, không ghi đè phần đã sửa. |
| R4 | **Đầu vào độc hại:** SSRF, prompt injection, SQL injection, XSS/chèn JavaScript, CSV injection. | **Đã chốt:** bộ phòng thủ đầy đủ ở mục 6.1, bắt buộc có security spec mới được coi là xong. Rủi ro còn lại: prompt injection không lọc được tuyệt đối, nhưng được khoanh vùng nhờ LLM không có tool gây tác động và output phải qua kiểm tra schema. |
| R5 | Lưu **API key của user** là dữ liệu nhạy cảm. | **Đã chốt:** mã hoá bằng AR Encryption, hiện dạng che, lọc khỏi log, xoá khi user xoá key hoặc tài khoản. |
| R6 | Một số trang chặn bot hoặc cần JavaScript mới hiện nội dung. | **Đã chốt:** v1 không dùng headless browser. App phát hiện các trường hợp này và hiện thông báo rõ ràng, nhắc user dán JD bằng tay (xem mục 3.2 bước 7). |
| R7 | **Song ngữ ngay từ v1** làm khối lượng nội dung tăng gần gấp đôi, bản dịch dễ bị chậm. | **Đã chốt:** chỉ dịch chuỗi giao diện (dữ liệu job giữ tiếng Anh); `i18n-tasks` trong CI báo lỗi khi thiếu key. |
| R8 | **Kanban trong v1** là phần nặng frontend nhất. | **Đã chốt:** SortableJS + Stimulus, trạng thái lưu phía server, có dropdown đổi trạng thái làm phương án dự phòng. |
| R9 | DaisyUI 6 hoặc Rails 8.2 có thể ra mắt trong lúc đang làm. | **Đã chốt:** ghim phiên bản; nâng cấp có chủ đích trong một PR riêng. |
| R10 | DB local trước đây chạy PostgreSQL 17; file dữ liệu không tương thích với 19. | **Đã chốt và đã xong:** Docker local đã nâng lên PostgreSQL 19 (volume mới) và đã chuyển dữ liệu cũ. |
| R11 | Chi phí Cloudflare + AWS mới là ước tính. | **Đã chốt:** kiểm tra lại giá trong plan deploy. |
