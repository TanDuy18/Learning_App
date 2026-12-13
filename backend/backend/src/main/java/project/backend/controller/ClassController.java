package project.backend.controller;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt; // Thêm import này
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import lombok.RequiredArgsConstructor;
import project.backend.dto.ClassDto.ClassCreateRequest;
import project.backend.dto.ClassDto.ClassResponse;
import project.backend.dto.ClassDto.StudentResponse;
import project.backend.dto.ClassDto.SubmissionResponse;
import project.backend.dto.ClassDto.AddStudentsRequest;
import project.backend.dto.ClassDto.AssignmentResponse;
import project.backend.dto.ClassDto.CreateAssignmentRequest;
import project.backend.entity.ClassGroup;
import project.backend.entity.User;
import project.backend.entity.ClassEnrollment;
import project.backend.entity.ClassQuiz;
import project.backend.entity.Quiz;
import project.backend.entity.QuizAttempt;
import project.backend.enums.AttemptStatus;
import project.backend.repository.ClassGroupRepository;
import project.backend.repository.SubjectRepository;
import project.backend.repository.UserRepository; // Thêm import này
import project.backend.repository.ClassEnrollmentRepository;
import project.backend.repository.ClassQuizRepository;
import project.backend.repository.QuizAttemptRepository;
import project.backend.repository.QuizRepository;

@RestController
@RequestMapping("api/v1/classes")
@RequiredArgsConstructor
public class ClassController {
    private final ClassGroupRepository classRepo;
    private final SubjectRepository subjectRepo;
    private final ClassEnrollmentRepository enrollmentRepo;
    private final UserRepository userRepo; // Thêm Repository này để tìm User
    private final ClassQuizRepository classQuizRepo;
    private final QuizAttemptRepository attemptRepo;
    private final QuizRepository quizRepo;

    @PostMapping
    @PreAuthorize("hasRole('LECTURER')")
    @Transactional
    public ResponseEntity<?> createClass(
            @RequestBody ClassCreateRequest req,
            @AuthenticationPrincipal Jwt jwt) { // Đổi thành Jwt

        // Lấy ID giảng viên từ Token
        Long userId = Long.valueOf(jwt.getSubject());
        User lecturer = userRepo.findById(userId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Không tìm thấy tài khoản"));

        ClassGroup newClass = new ClassGroup();
        newClass.setName(req.name());
        newClass.setSubject(req.subjectName());
        newClass.setSemester(req.semester());
        newClass.setLecturer(lecturer); // Gán giảng viên vừa tìm được
        newClass.setActive(true);

        classRepo.save(newClass);

        return ResponseEntity.ok("Tạo lớp thành công");
    }

    @GetMapping
    @PreAuthorize("hasRole('LECTURER')")
    @Transactional(readOnly = true)
    public ResponseEntity<?> getMyClasses(@AuthenticationPrincipal Jwt jwt) { // Đổi thành Jwt
        Long userId = Long.valueOf(jwt.getSubject());

        // Hàm findByLecturerOrderByCreatedAtDesc cần truyền vào User hoặc UserId
        List<ClassGroup> classes = classRepo.findByLecturerIdOrderByCreatedAtDesc(userId);

        List<ClassResponse> response = classes.stream().map(c -> new ClassResponse(
                c.getId(),
                c.getName(),
                c.getSubject(),
                c.getSemester(),
                c.getEnrollments().size() // Đếm số sinh viên
        )).toList();

        return ResponseEntity.ok(response);
    }

    @PostMapping("/{classId}/students")
    @PreAuthorize("hasRole('LECTURER')")
    @Transactional
    public ResponseEntity<?> addStudents(
            @PathVariable Long classId,
            @RequestBody AddStudentsRequest req,
            @AuthenticationPrincipal Jwt jwt) {

        Long userId = Long.valueOf(jwt.getSubject());

        ClassGroup group = classRepo.findById(classId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Lớp không tồn tại"));

        // Chỉ giảng viên tạo lớp mới được thêm sinh viên
        if (!group.getLecturer().getId().equals(userId)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Bạn không có quyền thêm sinh viên vào lớp này");
        }

        for (String email : req.emails()) {
            String cleanEmail = email.trim().toLowerCase();
            if (cleanEmail.isEmpty())
                continue;

            // Bỏ qua nếu email đã có trong lớp
            if (enrollmentRepo.existsByClassGroupIdAndEmail(classId, cleanEmail)) {
                continue;
            }

            ClassEnrollment enrollment = new ClassEnrollment();
            enrollment.setClassGroup(group);
            enrollment.setEmail(cleanEmail);

            // Nếu email này đã có tài khoản trong hệ thống -> Liên kết luôn
            userRepo.findByGmail(cleanEmail).ifPresent(enrollment::setStudent);

            enrollmentRepo.save(enrollment);
        }

        return ResponseEntity.ok("Thêm sinh viên thành công");
    }

    // Nhớ inject ClassEnrollmentRepository nhé
    @GetMapping("/{classId}/students")
    @PreAuthorize("hasRole('LECTURER')")
    @Transactional(readOnly = true)
    public ResponseEntity<?> getStudents(@PathVariable Long classId) {
        List<ClassEnrollment> enrollments = enrollmentRepo.findByClassGroupId(classId);

        List<StudentResponse> response = enrollments.stream().map(e -> {
            // Nếu đã có tài khoản (student != null) thì lấy tên, chưa có thì để trống
            String name = e.getStudent() != null && e.getStudent().getUsername() != null
                    ? e.getStudent().getUsername()
                    : e.getEmail().split("@")[0];
            return new StudentResponse(
                    e.getId(),
                    name,
                    e.getEmail(),
                    e.getStudent() == null // Nếu chưa có user -> isPending = true
            );
        }).toList();

        return ResponseEntity.ok(response);
    }

    @DeleteMapping("/{classId}/students/{studentId}")
    @PreAuthorize("hasRole('LECTURER')")
    @Transactional
    public ResponseEntity<?> removeStudent(
            @PathVariable Long classId,
            @PathVariable Long studentId,
            @AuthenticationPrincipal Jwt jwt) {

        Long userId = Long.valueOf(jwt.getSubject());

        // 1. Kiểm tra lớp có tồn tại không
        ClassGroup group = classRepo.findById(classId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Lớp không tồn tại"));

        // 2. Chỉ giảng viên tạo lớp mới có quyền xoá
        if (!group.getLecturer().getId().equals(userId)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Bạn không có quyền xoá sinh viên khỏi lớp này");
        }

        // 3. Tìm sinh viên trong lớp
        ClassEnrollment enrollment = enrollmentRepo.findById(studentId)
                .orElseThrow(
                        () -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy sinh viên trong lớp"));

        // 4. Đảm bảo sinh viên này thuộc đúng lớp này
        if (!enrollment.getClassGroup().getId().equals(classId)) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Sinh viên không thuộc lớp này");
        }

        // 5. Xoá
        enrollmentRepo.delete(enrollment);

        return ResponseEntity.ok("Xoá sinh viên thành công");
    }

    @GetMapping("/{classId}/assignments")
    @PreAuthorize("hasRole('LECTURER')")
    @Transactional(readOnly = true)
    public ResponseEntity<?> getAssignments(@PathVariable Long classId) {
        ClassGroup group = classRepo.findById(classId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Lớp không tồn tại"));

        List<ClassQuiz> assignments = classQuizRepo.findByClassGroupIdOrderByStartTimeDesc(classId);
        int totalStudents = group.getEnrollments().size();

        List<AssignmentResponse> response = assignments.stream().map(a -> {
            LocalDateTime now = LocalDateTime.now();
            String statusText;
            boolean isActive = false;
            DateTimeFormatter formatter = DateTimeFormatter.ofPattern("dd/MM, HH:mm");

            // Xử lý logic trạng thái
            if (a.getStartTime() != null && now.isBefore(a.getStartTime())) {
                statusText = "Chưa mở • mở lúc " + a.getStartTime().format(formatter);
            } else if (a.getDeadline() != null && now.isAfter(a.getDeadline())) {
                statusText = "Đã đóng • đóng lúc " + a.getDeadline().format(formatter);
            } else if (a.getDeadline() != null) {
                statusText = "Đang mở • đóng " + a.getDeadline().format(formatter);
                isActive = true;
            } else {
                statusText = "Đang mở";
                isActive = true;
            }

            // SỬA Ở ĐÂY: Lấy title an toàn
            String title = (a.getTitle() != null) ? a.getTitle()
                    : (a.getQuiz() != null ? a.getQuiz().getTitle() : "Bài tập");

            // SỬA Ở ĐÂY: Đếm submitted an toàn, tránh lỗi null
            int submitted = 0;
            if (a.getQuiz() != null) {
                submitted = attemptRepo.countUniqueStudentsSubmitted(a.getQuiz().getId(), AttemptStatus.SUBMITTED);
            }

            return new AssignmentResponse(
                    a.getId(),
                    title,
                    statusText,
                    isActive,
                    submitted,
                    totalStudents);
        }).toList();

        return ResponseEntity.ok(response);
    }

    @PostMapping("/{classId}/assignments")
    @PreAuthorize("hasRole('LECTURER')")
    @Transactional
    public ResponseEntity<?> createAssignment(
            @PathVariable Long classId,
            @RequestBody CreateAssignmentRequest req,
            @AuthenticationPrincipal Jwt jwt) {

        Long userId = Long.valueOf(jwt.getSubject());
        ClassGroup group = classRepo.findById(classId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Lớp không tồn tại"));

        ClassQuiz assignment = new ClassQuiz();
        assignment.setClassGroup(group);
        assignment.setTitle(req.title()); // LƯU TITLE
        assignment.setType(req.type());
        assignment.setStartTime(req.startTime());
        assignment.setDeadline(req.endTime());

        // Chỉ tìm Quiz nếu có truyền quizId (Dành cho Kiểm tra)
        if (req.quizId() != null && req.quizId() > 0) {
            Quiz quiz = quizRepo.findById(req.quizId())
                    .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Đề thi không tồn tại"));
            assignment.setQuiz(quiz);
        }

        classQuizRepo.save(assignment);
        return ResponseEntity.ok("Giao bài thành công");
    }

    @GetMapping("/{classId}/assignments/{assignmentId}/submissions")
    @PreAuthorize("hasRole('LECTURER')")
    @Transactional(readOnly = true)
    public ResponseEntity<?> getSubmissions(
            @PathVariable Long classId,
            @PathVariable Long assignmentId) {

        ClassGroup group = classRepo.findById(classId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Lớp không tồn tại"));

        ClassQuiz assignment = classQuizRepo.findById(assignmentId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Bài giao không tồn tại"));

        // Lấy tất cả sinh viên trong lớp
        List<ClassEnrollment> enrollments = enrollmentRepo.findByClassGroupId(classId);

        // Lấy tất cả các lượt làm bài của đề thi này (nếu là bài kiểm tra)
        List<QuizAttempt> attempts = new ArrayList<>();
        if (assignment.getQuiz() != null) {
            // SỬA TẠI ĐÂY: Dùng findByQuiz_Id (có dấu gạch dưới) thay vì findByQuizId
            attempts = attemptRepo.findByQuizId(assignment.getQuiz().getId());
        }

        // Map userId -> QuizAttempt (Lấy lần nộp cuối cùng)
        Map<Long, QuizAttempt> attemptMap = attempts.stream()
                .collect(Collectors.toMap(
                        a -> a.getUser().getId(),
                        a -> a,
                        (a1, a2) -> a2));

        DateTimeFormatter formatter = DateTimeFormatter.ofPattern("HH:mm, dd/MM/yyyy");

        // SỬA TẠI ĐÂY: Lọc sinh viên null trước khi map, tránh lỗi Object
        List<SubmissionResponse> response = enrollments.stream()
                .filter(e -> e.getStudent() != null) // Lọc bỏ email chưa đăng ký
                .map(e -> {
                    User student = e.getStudent();
                    QuizAttempt attempt = attemptMap.get(student.getId());
                    boolean isSubmitted = attempt != null && attempt.getStatus() == AttemptStatus.SUBMITTED;

                    String submittedAt = isSubmitted && attempt.getSubmittedAt() != null
                            ? attempt.getSubmittedAt().format(formatter)
                            : null;
                    Double score = isSubmitted ? attempt.getScore() : null;

                    return new SubmissionResponse(
                            student.getId(),
                            student.getUsername(),
                            student.getGmail(),
                            isSubmitted,
                            submittedAt,
                            score,
                            null // fileUrl
                    );
                }).toList();

        return ResponseEntity.ok(response);
    }

    @DeleteMapping("/{classId}/assignments/{assignmentId}")
    @PreAuthorize("hasRole('LECTURER')")
    @Transactional
    public ResponseEntity<?> deleteAssignment(
            @PathVariable Long classId,
            @PathVariable Long assignmentId,
            @AuthenticationPrincipal Jwt jwt) {

        Long userId = Long.valueOf(jwt.getSubject());
        ClassGroup group = classRepo.findById(classId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Lớp không tồn tại"));

        if (!group.getLecturer().getId().equals(userId)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Không có quyền xoá");
        }

        ClassQuiz assignment = classQuizRepo.findById(assignmentId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Bài giao không tồn tại"));

        classQuizRepo.delete(assignment);
        return ResponseEntity.ok("Xoá bài giao thành công");
    }

    @DeleteMapping("/{classId}")
    @PreAuthorize("hasRole('LECTURER')")
    @Transactional
    public ResponseEntity<?> deleteClass(
            @PathVariable Long classId,
            @AuthenticationPrincipal Jwt jwt) {

        Long userId = Long.valueOf(jwt.getSubject());
        ClassGroup group = classRepo.findById(classId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Lớp không tồn tại"));

        if (!group.getLecturer().getId().equals(userId)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Không có quyền xoá");
        }

        // Xoá thủ công các dữ liệu con để tránh lỗi khoá ngoại (Foreign Key)
        classQuizRepo.deleteAll(classQuizRepo.findByClassGroupIdOrderByStartTimeDesc(classId));
        enrollmentRepo.deleteAll(enrollmentRepo.findByClassGroupId(classId));

        classRepo.delete(group);
        return ResponseEntity.ok("Xoá lớp thành công");
    }
}
