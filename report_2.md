# [REPORT 2] KIẾN TRÚC CLEAN ARCHITECTURE, CSDL MYSQL & CORE IMPLEMENTATION (M2 - 15%)

**Học phần:** Phát triển Ứng dụng Di động Đa nền tảng (Cross-Platform Mobile App Development)  
**Khoa:** Khoa học Máy tính — Trường Đại học Công nghệ Thông tin và Truyền thông Việt - Hàn (VKU)  
**Giảng viên phụ trách:** TS. Nguyễn Thanh Tuấn  
**Tên đề tài:** Ứng dụng di động EduQuiz — Nền tảng Quản lý Lớp học, Giao bài tập và Tổ chức Thi trực tuyến tích hợp Giám sát Trí tuệ Nhân tạo (AI Proctoring)  
**Tên nhóm:** Nhóm [Điền số nhóm của bạn] • **Năm học:** Học kỳ 1 (2026 - 2027)

---

## 1. TRIỂN KHAI KIẾN TRÚC CLEAN ARCHITECTURE (CLEAN ARCHITECTURE IMPLEMENTATION)

Ứng dụng di động **EduQuiz** được thiết kế tuân thủ nghiêm ngặt nguyên lý Clean Architecture 3 tầng, tách biệt hoàn toàn giữa giao diện người dùng, nghiệp vụ lõi và nguồn dữ liệu:

```text
┌─────────────────────────────────────────────────────────────┐
│ 1. PRESENTATION LAYER (Giao diện & Quản trị trạng thái)     │
│  - GoRouter (Quản lý luồng màn hình, bảo vệ Route thi)      │
│  - UI Components (Material 3, Responsive, Dark Mode)        │
│  - Riverpod State Providers (auth, class, exam, camera)     │
└──────────────────────────────┬──────────────────────────────┘
                               │ Gọi tương tác (Actions)
                               ▼
┌─────────────────────────────────────────────────────────────┐
│ 2. DOMAIN LAYER (Nghiệp vụ Giáo dục & Thực thể)             │
│  - Entities & Models: Class, Quiz, Question, Attempt, User  │
│  - Business Rules: Tính điểm tự động, Đếm vi phạm thi       │
│  - Exam Logic: Đếm ngược thời gian, Tự động nộp khi hết giờ │
└──────────────────────────────┬──────────────────────────────┘
                               │ Phụ thuộc Interface
                               ▼
┌─────────────────────────────────────────────────────────────┐
│ 3. DATA LAYER (Nguồn dữ liệu & Tích hợp Mạng)               │
│  - Dio HTTP Client (Interceptor JWT Token, xử lý lỗi)       │
│  - Local Storage (Flutter Secure Storage cho Auth Token)    │
│  - API Repositories (AuthRepo, ClassRepo, ExamRepo)         │
└─────────────────────────────────────────────────────────────┘

```

1.1. Presentation Layer (Tầng hiển thị)

    Điều hướng (Routing): Tận dụng sức mạnh của GoRouter để quản lý luồng màn hình phức tạp. Đặc biệt, sử dụng parentNavigatorKey để ẩn Bottom Navigation Bar khi vào phòng thi, tạo không gian tập trung tối đa.

    Quản trị trạng thái (Riverpod): Tách biệt logic giao diện khỏi luồng tải dữ liệu (authControllerProvider, classAssignmentsProvider). Hỗ trợ cache dữ liệu và tự động refresh khi có thay đổi.

    UI/UX Tối ưu cho Thi cử:

        Giao diện làm bài trắc nghiệm tối giản, nút bấm lớn, dễ thao tác trên điện thoại.

        Màn hình Proctoring (Giám sát) có nền tối, hiển thị rõ các điều khoản cam kết trước khi vào thi.

1.2. Domain Layer (Tầng nghiệp vụ lõi)

    Chứa toàn bộ các định nghĩa Model độc lập (AssignedItem, PlayAttempt, PlayQuestion, StudentModel, ClassAssignmentModel).

    Thuật toán xử lý thời gian thực:
    Trạng thaˊi baˋi thi={Chưa mởkhi now<startTimeĐang mởkhi startTime≤now≤deadlineQuaˊ hạnkhi now>deadlineTrạng thaˊi baˋi thi=⎩
    ⎨
    ⎧​Chưa mởĐang mởQuaˊ hạn​khi now<startTimekhi startTime≤now≤deadlinekhi now>deadline​

    Quy tắc chống gian lận (Anti-Cheat): Đếm số lần mất khuôn mặt qua Camera (>5s) và số lần thu nhỏ ứng dụng (Background), tự động nộp bài nếu vi phạm quá giới hạn cho phép.

1.3. Data Layer (Tầng dữ liệu)

    Triển khai bộ điều hợp HTTP Client mạnh mẽ với Dio:

        Tự động đính kèm JWT Bearer Token vào Header.

        Các Repositories gọi API tương ứng (/classes, /quizzes, /attempts).

        Xử lý lỗi mạng (Timeout, mất kết nối) và hiển thị thông báo thân thiện cho người dùng.

2. LƯỢC ĐỒ CƠ SỞ DỮ LIỆU & CHÍNH SÁCH BẢO MẬT (DATABASE SCHEMA & SECURITY)

Hệ thống cơ sở dữ liệu quan hệ được triển khai trên MySQL với cấu trúc chuẩn hóa gồm các bảng quan hệ chặt chẽ:

Sơ đồ Entity-Relationship Diagram (ERD) toàn hệ thống EduQuiz:

(Chèn ảnh sơ đồ ERD của bạn vào đây. Nếu chưa có, bạn có thể vẽ bằng draw.io với các bảng chính: users, class_groups, class_enrollments, class_quizzes, quizs, questions, question_options, quiz_attempts, attempt_answers)

    Chú thích: Lược đồ bao gồm các bảng quản lý Người dùng (Phân quyền Giảng viên/Sinh viên), Lớp học, Danh sách sinh viên tham gia lớp, Đề thi, Câu hỏi, Đáp án, và Lượt làm bài (Attempts). Các khóa ngoại (Foreign Key) được thiết lập đầy đủ để đảm bảo tính toàn vẹn dữ liệu.

2.1. Phân quyền và Bảo mật (Spring Security + JWT)

    Xác thực không trạng thái (Stateless): Sử dụng JWT (JSON Web Token) với thuật toán HS256. Khi đăng nhập, Server trả về Access Token và Refresh Token.

    Phân quyền theo Role (RBAC):

        ROLE_LECTURER: Có quyền tạo lớp, giao bài, xem tiến độ sinh viên.

        ROLE_USER (Sinh viên): Chỉ có quyền xem bài được giao, làm bài và nộp bài.

    Chặn truy cập trái phép:
    java

    // Ví dụ trong Spring Boot: Chỉ Giảng viên mới được tạo lớp
    @PreAuthorize("hasRole('LECTURER')")
    @PostMapping("/classes")
    public ResponseEntity<?> createClass(...) { ... }

3. TIẾN ĐỘ TRIỂN KHAI CÁC TÍNH NĂNG CỐT LÕI (CORE FEATURE IMPLEMENTATION)

    Module Xác thực & Phân quyền (Authentication & Roles): Đăng nhập bằng Google và Password. Cấp phát JWT, lưu trữ an toàn bằng flutter_secure_storage. Phân tách giao diện Lecturer và Student.

    Module Quản lý Lớp học (Class Management): Giảng viên tạo lớp, thêm sinh viên bằng danh sách email. Tự động map tài khoản khi sinh viên đăng nhập.

    Module Giao bài & Làm bài (Assignment & Exam Engine): Giảng viên giao bài (Home Work) hoặc giao đề thi (Exam) kèm thời gian mở/đóng. Sinh viên xem danh sách bài tập (phân loại Hôm nay, Quá hạn, Sắp tới) và bấm vào làm bài.

    Module Giám sát AI & Chống gian lận (AI Proctoring & Anti-Cheat):

        Tích hợp Camera trước và Google ML Kit để nhận diện khuôn mặt liên tục.

        Áp dụng kỹ thuật Throttling (500ms/frame) để tối ưu nhiệt độ thiết bị.

        Chặn nút Back bằng PopScope, cảnh báo đỏ và đếm vi phạm khi sinh viên cố tình thu nhỏ app.
