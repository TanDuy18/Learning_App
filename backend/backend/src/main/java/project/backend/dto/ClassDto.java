package project.backend.dto;

import java.time.LocalDateTime;
import java.util.List;

public class ClassDto {

    public record ClassCreateRequest(
            String name,
            String subjectName,
            String semester) {
    }

    public record ClassResponse(
            Long id,
            String name,
            String subject,
            String semester,
            int studentCount) {
    }

    public record AddStudentsRequest(List<String> emails) {
    }

    public record StudentResponse(
            Long id,
            String name,
            String email,
            boolean isPending) {
    }

    public record AssignmentResponse(
            Long id,
            String title,
            String statusText,
            boolean isActive,
            int submitted,
            int total) {
    }

    public record CreateAssignmentRequest(
            Long quizId,
            String title,
            String type, // "HOMEWORK" hoặc "EXAM"
            LocalDateTime startTime,
            LocalDateTime endTime) {
    }

    public record SubmissionResponse(
            Long studentId,
            String studentName,
            String studentEmail,
            boolean isSubmitted,
            String submittedAt,
            Double score,
            String fileUrl) {
    }

    public record StudentAssignedTaskResponse(
            Long id,
            Long quizId,
            String type,
            String title,
            String subject,
            String teacherName,
            String opensAt,
            String closesAt,
            Integer durationMinutes,
            boolean isSubmitted) {
    }
}
