# [REPORT 1] ĐỀ XUẤT ĐỀ TÀI, YÊU CẦU NGHIỆP VỤ & FIGMA INTERACTIVE PROTOTYPE (M1 - 10%)

**Học phần:** Phát triển Ứng dụng Di động Đa nền tảng (Cross-Platform Mobile App Development)  
**Khoa:** Khoa học Máy tính — Trường Đại học Công nghệ Thông tin và Truyền thông Việt - Hàn (VKU)  
**Giảng viên phụ trách:** TS. Nguyễn Thanh Tuấn  
**Tên đề tài (Tiếng Việt):** Ứng dụng di động EduQuiz — Nền tảng Quản lý Lớp học, Giao bài tập và Tổ chức Thi trực tuyến tích hợp Giám sát Trí tuệ Nhân tạo (AI Proctoring)  
**Tên đề tài (Tiếng Anh):** EduQuiz — Cross-Platform Mobile Application for Class Management, Assignment Distribution and AI-Proctored Online Examinations  
**Tên nhóm:** Nhóm [Điền số nhóm của bạn] • **Năm học:** Học kỳ 1 (2026 - 2027)

---

## 1. ĐỘNG LỰC ĐỀ TÀI & BỐI CẢNH THỰC TIỄN (PROJECT MOTIVATION & PROBLEM STATEMENT)

### 1.1. Bối cảnh & Vấn đề thực tế
Trong bối cảnh chuyển đổi số giáo dục diễn ra mạnh mẽ, việc quản lý lớp học và tổ chức thi cử trực tuyến vẫn còn nhiều bất cập:
1. **Sự phân mảnh trong công cụ dạy học:** Giảng viên thường phải sử dụng quá nhiều nền tảng cùng lúc (Google Classroom để giao bài, Google Forms để làm bài kiểm tra, Zalo để nhắc nhở sinh viên). Điều này gây mất thời gian và khó theo dõi tiến độ tổng thể.
2. **Khó khăn trong việc giám sát thi cử:** Khi tổ chức thi trực tuyến, giảng viên gần như không thể kiểm soát được sinh viên có gian lận hay không (nhờ người thi hộ, mở tài liệu, hoặc thoát khỏi màn hình thi).
3. **Trải nghiệm sinh viên chưa tốt:** Sinh viên dễ bỏ lỡ hạn nộp bài tập do thông báo phân tán, hoặc gặp khó khăn khi phải làm bài trên các giao diện web không tối ưu cho thiết bị di động.

**EduQuiz** ra đời nhằm giải quyết triệt để các vấn đề trên bằng cách cung cấp một nền tảng "All-in-one" trên thiết bị di động:
* Giúp Giảng viên dễ dàng tạo lớp học, quản lý sinh viên (thêm bằng email), giao bài tập và tổ chức các kỳ thi (giữa kỳ, cuối kỳ).
* Tích hợp **Trí tuệ Nhân tạo (AI)** trực tiếp trên thiết bị để giám sát kỳ thi: Nhận diện khuôn mặt qua Camera, cảnh báo khi thí sinh rời mắt khỏi màn hình hoặc vắng mặt.
* Chặn đứng các hành vi gian lận: Ngăn không cho người dùng thoát khỏi ứng dụng (Anti-cheat) hoặc thu nhỏ ứng dụng trong suốt thời gian làm bài.

### 1.2. Chân dung Người dùng Mục tiêu (Target User Personas)
* **Persona 1 - Giảng viên (Lecturer):**
  * *Đặc điểm:* Quản lý nhiều lớp học, cần công cụ để giao bài tập nhóm, tạo đề thi trắc nghiệm và theo dõi tiến độ nộp bài của sinh viên.
  * *Nhu cầu cốt lõi:* Giao diện quản lý trực quan, tính năng giao bài nhanh chóng, xem được thống kê (bao nhiêu em đã nộp/chưa nộp), và đặc biệt cần công cụ chống gian lận khi cho sinh viên thi trực tuyến.
* **Persona 2 - Sinh viên (Student):**
  * *Đặc điểm:* Sử dụng điện thoại thông minh thường xuyên, cần quản lý lịch học và deadline bài tập.
  * *Nhu cầu cốt lõi:* Xem được danh sách các bài tập sắp đến hạn, nhận thông báo, tham gia thi với thao tác đơn giản và xem kết quả điểm số ngay sau khi nộp bài.

### 1.3. User Story Tiêu biểu
* *"Là một Giảng viên, tôi muốn tạo một kỳ thi giữa kỳ kéo dài 45 phút và bật tính năng giám sát AI Camera để đảm bảo sinh viên không mở tài liệu hay nhờ người thi hộ."*
* *"Là một Sinh viên, tôi muốn mở app lên để xem hôm nay có bài tập nào cần nộp không, và khi bấm vào làm bài thi, app sẽ yêu cầu tôi bật Camera trước khi bắt đầu tính giờ."*

---

## 2. PHẠM VI HỆ THỐNG & ĐẶC TẢ YÊU CẦU NGHIỆP VỤ (SYSTEM SCOPE & FUNCTIONAL SPECIFICATIONS)

| STT | Phân hệ (Module) | Tính năng chi tiết | Mức ưu tiên | Mô tả nghiệp vụ & Phạm vi kỹ thuật |
|:---:|---|---|:---:|---|
| **1** | **Xác thực & Phân quyền (Auth & Roles)** | Đăng nhập (Google/Password), JWT token, Phân quyền Giảng viên / Sinh viên | **Must-Have** | Xác thực qua Spring Security + JWT. Phân tách rõ ràng giao diện và quyền hạn giữa tài khoản Lecturer và Student. |
| **2** | **Quản lý Lớp học (Class Management)** | Tạo lớp, Thêm sinh viên bằng Gmail, Xem danh sách lớp | **Must-Have** | Giảng viên tạo lớp, mời sinh viên tham gia qua email. Backend tự động liên kết tài khoản sinh viên vào lớp khi họ đăng nhập. |
| **3** | **Giao bài & Giao đề (Assignment Distribution)** | Giao bài tập tự luận (Home Work), giao đề thi (Exam), cài đặt hạn chót | **Must-Have** | Giảng viên chọn đề thi và ấn giao cho lớp. Hệ thống lưu thời gian mở/đóng và hiển thị đếm ngược thời gian thực cho sinh viên. |
| **4** | **Giám sát thi bằng AI (AI Proctoring)** | Bật Camera trước, nhận diện khuôn mặt, cảnh báo vi phạm | **Must-Have** | Sử dụng Google ML Kit (On-device AI) phát hiện khuôn mặt. Nếu sinh viên quay mặt đi hoặc che Camera quá 5 giây, hệ thống ghi nhận vi phạm. |
| **5** | **Chống gian lận (Anti-Cheat)** | Chặn thoát app, phát hiện thu nhỏ ứng dụng (Background) | **Must-Have** | Sử dụng `PopScope` chặn nút Back. Lắng nghe vòng đời App, nếu sinh viên cố tình thoát ra ngoài (mở app khác, tắt màn hình) sẽ bị đếm vi phạm. |
| **6** | **Làm bài & Tính điểm (Exam Engine)** | Làm trắc nghiệm, Auto-save đáp án, Tự động nộp khi hết giờ, Chấm điểm | **Must-Have** | Đếm ngược thời gian thực. Nếu hết giờ tự động thu bài. Backend tự động tính điểm và trả về kết quả ngay lập tức. |
| **7** | **Theo dõi Tiến độ (Progress Tracking)** | Xem danh sách đã nộp/chưa nộp, Xem điểm số | **Should-Have** | Giảng viên xem được thống kê tỉ lệ nộp bài của lớp. Sinh viên xem lại lịch sử điểm thi và bài tập đã nộp. |

---

## 3. TECH STACK & KIẾN TRÚC BAN ĐẦU (TECH STACK & INITIAL ARCHITECTURE)

### 3.1. Danh mục Công nghệ Lựa chọn
* **Mobile Client Framework:** **Flutter (Dart)** đảm bảo tính đa nền tảng (Android, iOS, Web), mang lại hiệu năng Native và UI đồng nhất.
* **Kiến trúc Di động:** Áp dụng Clean Architecture kết hợp **Riverpod** (State Management) giúp quản lý luồng dữ liệu (Auth, Class, Exam) chặt chẽ và dễ dàng test.
* **Điều hướng (Routing):** **GoRouter** quản lý luồng màn hình phức tạp, hỗ trợ bảo vệ các route (ví dụ: không cho phép Back khi đang thi).
* **Backend API Gateway:** **Java Spring Boot** xử lý logic nghiệp vụ mạnh mẽ, bảo mật cao với Spring Security (JWT) và quản lý cơ sở dữ liệu qua Spring Data JPA.
* **Cơ sở Dữ liệu:** **MySQL** lưu trữ dữ liệu quan hệ (Users, Classes, Quizzes, Attempts, Enrollments).
* **Trí tuệ Nhân tạo (AI & Proctoring):** 
  * *Camera AI:* Package `camera` kết hợp **Google ML Kit Face Detection** (chạy Offline trên thiết bị, đảm bảo quyền riêng tư và tốc độ xử lý).
  * *Tối ưu hóa:* Áp dụng kỹ thuật Throttling (giới hạn FPS) để giám sát mượt mà mà không làm nóng thiết bị.

### 3.2. Đường link Figma Interactive Prototype
* **🔗 Figma Prototype URL:** `https://www.figma.com/design/pmB8oYFGjfcwEuNlrGJ607/Final-Project-2?node-id=0-1&p=f&t=rxcNk47xFAFnBtJb-0` *(Đã thiết kế chuẩn Design System hiện đại: font Inter, UI sáng/tối, tối ưu hóa các luồng: Auth, Dashboard Lecturer, Dashboard Student, Create Assignment, Exam Play (AI Proctoring), Result).*
* **🔗 GitHub Repository:** `https://github.com/TanDuy18/EduQuiz_finalProject`
