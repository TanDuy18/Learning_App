package project.backend.controller;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;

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
import project.backend.dto.ClassDto.AddStudentsRequest;
import project.backend.dto.ClassDto.AssignmentResponse;
import project.backend.dto.ClassDto.CreateAssignmentRequest;
import project.backend.entity.ClassGroup;
import project.backend.entity.User;
import project.backend.entity.ClassEnrollment;
import project.backend.entity.ClassQuiz;
import project.backend.entity.Quiz;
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

            // Xử lý logic trạng thái dựa vào startTime và deadline của ClassQuiz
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

            int submitted = attemptRepo.countUniqueStudentsSubmitted(a.getQuiz().getId(), AttemptStatus.SUBMITTED);

            return new AssignmentResponse(
                    a.getId(),
                    a.getQuiz().getTitle(),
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
        assignment.setType(req.type()); // HOMEWORK hoặc EXAM
        assignment.setStartTime(req.startTime());
        assignment.setDeadline(req.endTime());
        
        // NẾU CÓ QUIZ_ID THÌ MỚI TÌM ĐỀ THI (Dành cho Kiểm tra)
        if (req.quizId() != null) {
            Quiz quiz = quizRepo.findById(req.quizId())
                    .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Đề thi không tồn tại"));
            assignment.setQuiz(quiz);
        }

        classQuizRepo.save(assignment);
        return ResponseEntity.ok("Giao bài thành công");
    }
}
