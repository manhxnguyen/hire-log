Dự án: Hirelog – Trình quản lý ứng tuyển việc làm

Project: Hirelog – Job Application Tracker

⸻

1. Giới thiệu / Introduction

Mục tiêu / Purpose
Hirelog giúp người dùng quản lý toàn bộ quá trình ứng tuyển – từ việc lưu job, theo dõi trạng thái, ghi chú buổi phỏng vấn đến lưu thông tin công ty và referral – trong một nền tảng duy nhất.
Hirelog helps users manage the entire job application process — from saving job listings, tracking application status, and recording interview details to storing company and referral information — all in one platform.

Phạm vi / Scope
Ứng dụng này phục vụ cá nhân đang tìm việc hoặc muốn theo dõi hành trình ứng tuyển của mình một cách có tổ chức.
The application serves individuals who are actively job hunting or wish to keep an organized record of their job search journey.

⸻

2. Yêu cầu chức năng / Functional Requirements

2.1. Quản lý đơn ứng tuyển / Application Management

Hệ thống cho phép người dùng:
	•	Tạo mới, chỉnh sửa, hoặc xóa một đơn ứng tuyển.
Create, update, and delete job applications.
	•	Lưu thông tin chi tiết của từng đơn ứng tuyển, bao gồm:
	•	Tiêu đề công việc / Job title
	•	Tên công ty / Company name
	•	Mô tả công việc dạng text / Job description (text format)
	•	Link JD trên LinkedIn / JD LinkedIn link
	•	Link JD trên website công ty / JD official link
	•	Trạng thái ứng tuyển / Application status
	•	Hình thức làm việc / Location type (Remote, Hybrid, Onsite)
	•	Loại hợp đồng / Employment type (Contract, Contract-to-hire, Full-time)
	•	Thông tin HR / HR contact name + LinkedIn link
	•	Thông tin referral / Asked referral (Yes/No) + Referral resource (name, LinkedIn link)
	•	Xem danh sách tất cả các đơn ứng tuyển theo trạng thái hoặc công ty.
View a list of applications filtered by status or company.
	•	Tìm kiếm hoặc lọc job theo nhiều tiêu chí (trạng thái, công ty, loại hợp đồng, v.v.).
Search or filter jobs by multiple criteria (status, company, contract type, etc.).

⸻

2.2. Quản lý vòng phỏng vấn / Interview Rounds Management

Hệ thống cho phép người dùng:
	•	Thêm, chỉnh sửa hoặc xóa các vòng phỏng vấn cho từng job.
Add, edit, or delete interview rounds for each job.
	•	Lưu thông tin chi tiết cho từng vòng phỏng vấn:
	•	Tên vòng / Round name or number
	•	Ngày, giờ / Date and time
	•	Người phỏng vấn / Interviewers
	•	Loại phỏng vấn / Interview type (phone screening, technical, behavioral, culture fit, etc.)
	•	Ghi chú hoặc feedback / Notes or feedback
	•	Xem danh sách toàn bộ các vòng phỏng vấn của một job.
View all interview rounds related to a specific job.
	•	Gắn nhắc lịch hoặc thông báo trước khi đến giờ phỏng vấn (tùy chọn).
Optionally attach reminders or notifications before interview time.

⸻

2.3. Quản lý thông tin công ty / Company Information Management

Hệ thống cho phép người dùng:
	•	Lưu và cập nhật thông tin công ty:
	•	Tên công ty / Company name
	•	Website / Company website
	•	Ghi chú / Notes
	•	Đánh giá / Rating
	•	Địa điểm / Location
	•	Loại công ty / Company type (Direct hoặc Staffing agency)
	•	Liên kết các job applications thuộc cùng một công ty.
Link multiple job applications under the same company.

⸻

2.4. Ghi chú & Tìm kiếm / Notes & Search
	•	Người dùng có thể thêm ghi chú cá nhân cho từng job hoặc vòng phỏng vấn.
Users can add personal notes for each job or interview round.
	•	Hỗ trợ tìm kiếm toàn văn theo tiêu đề job, tên công ty, hoặc nội dung JD.
Support full-text search by job title, company name, or JD content.

⸻

2.5. Báo cáo & Xuất dữ liệu / Reports & Export
	•	Hệ thống có thể xuất danh sách job applications ra CSV hoặc PDF.
Allow exporting job application data to CSV or PDF files.
	•	Thống kê cơ bản:
	•	Số lượng job theo trạng thái (applied, interviewing, offer, v.v.)
	•	Tỷ lệ thành công của phỏng vấn / Interview success rate
	•	Tổng số offer nhận được
Basic analytics such as job count by status, success rate, and number of offers.

⸻

3. Yêu cầu phi chức năng / Non-Functional Requirements

3.1. Hiệu năng / Performance
	•	Ứng dụng phải phản hồi trong vòng < 2 giây cho các thao tác cơ bản (tìm kiếm, tạo mới, cập nhật).
App should respond within 2 seconds for basic operations (search, create, update).

3.2. Khả năng mở rộng / Scalability
	•	Thiết kế hệ thống cần cho phép mở rộng để hỗ trợ nhiều người dùng hoặc tính năng trong tương lai.
The system should be designed to scale horizontally for more users and features.