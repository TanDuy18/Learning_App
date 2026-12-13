package project.backend.controller;

import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import lombok.RequiredArgsConstructor;
import project.backend.dto.ClassDto.StudentAssignedTaskResponse;
import project.backend.entity.ClassQuiz;
import project.backend.entity.QuizAttempt;
import project.backend.enums.AttemptStatus;
import project.backend.repository.ClassQuizRepository;
import project.backend.repository.QuizAttemptRepository;

import java.util.List;
import java.util.Optional;

@RestController
@RequestMapping("api/v1/student")
@RequiredArgsConstructor
public class StudentController {

    private final ClassQuizRepository classQuizRepo;
    private final QuizAttemptRepository attemptRepo;

    @GetMapping("/assignments")
    @PreAuthorize("hasAnyRole('USER')") // Cho phép cả sinh viên test
    @Transactional(readOnly = true)
    public ResponseEntity<?> getMyAssignments(@AuthenticationPrincipal Jwt jwt) {
        Long studentId = Long.valueOf(jwt.getSubject());

        // 1. Lấy tất cả ClassQuiz thuộc các lớp mà sinh viên này tham gia
        List<ClassQuiz> assignments = classQuizRepo.findAssignmentsByStudentId(studentId);

        // 2. Map sang DTO
        List<StudentAssignedTaskResponse> response = assignments.stream().map(a -> {
            boolean isSubmitted = false;
            
            // Nếu là Kiểm tra và có Đề thi -> Check xem đã làm chưa
            if (a.getQuiz() != null) {
                Optional<QuizAttempt> attempt = attemptRepo.findFirstByUser_IdAndQuiz_IdAndStatusOrderByStartedAtDesc(
                        studentId, a.getQuiz().getId(), AttemptStatus.SUBMITTED);
                isSubmitted = attempt.isPresent();
            }
            // (Nếu là Bài tập nộp file, sau này bạn query bảng nộp bài để check)

            return new StudentAssignedTaskResponse(
                a.getId(),
                a.getQuiz() != null ? a.getQuiz().getId() : null,
                a.getType() != null ? a.getType() : "HOMEWORK",
                a.getTitle() != null ? a.getTitle() : (a.getQuiz() != null ? a.getQuiz().getTitle() : "Bài tập"),
                a.getClassGroup().getSubject(),
                a.getClassGroup().getLecturer().getUsername(),
                a.getStartTime() != null ? a.getStartTime().toString() : null,
                a.getDeadline() != null ? a.getDeadline().toString() : null,
                a.getQuiz() != null ? a.getQuiz().getDurationMinutes() : null,
                isSubmitted
            );
        }).toList();

        return ResponseEntity.ok(response);
    }
}
