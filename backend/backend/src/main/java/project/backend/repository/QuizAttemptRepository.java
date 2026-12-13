package project.backend.repository;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import project.backend.entity.QuizAttempt;
import project.backend.enums.AttemptStatus;
import project.backend.enums.QuizMode;

public interface QuizAttemptRepository extends JpaRepository<QuizAttempt, Long> {

    @EntityGraph(attributePaths = "quiz")
    List<QuizAttempt> findByUser_IdAndStatusOrderByStartedAtDesc(Long userId, AttemptStatus status);

    Optional<QuizAttempt> findByIdAndUser_Id(Long id, Long userId);

    /** Lượt đang làm dở cùng đề + cùng chế độ, để "làm tiếp". */
    Optional<QuizAttempt> findFirstByUser_IdAndQuiz_IdAndModeAndStatusOrderByStartedAtDesc(
            Long userId, Long quizId, QuizMode mode, AttemptStatus status);

    Optional<QuizAttempt> findFirstByUser_IdAndQuiz_IdAndStatusOrderByStartedAtDesc(
            Long userId, Long quizId, AttemptStatus status);

    @Query("SELECT COUNT(DISTINCT a.user.id) FROM QuizAttempt a " +
            "WHERE a.quiz.id = :quizId AND a.status = :status")
    int countUniqueStudentsSubmitted(@Param("quizId") Long quizId, @Param("status") AttemptStatus status);

    @EntityGraph(attributePaths = { "user" })
    List<QuizAttempt> findByQuizId(Long quizId);
}
