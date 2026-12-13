package project.backend.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import project.backend.entity.ClassQuiz;
import java.util.List;

public interface ClassQuizRepository extends JpaRepository<ClassQuiz, Long> {

    // Dùng LEFT JOIN FETCH để lấy được cả bài tập không có quiz_id
    @Query("SELECT cq FROM ClassQuiz cq LEFT JOIN FETCH cq.quiz WHERE cq.classGroup.id = :classId ORDER BY cq.startTime DESC")
    List<ClassQuiz> findByClassGroupIdOrderByStartTimeDesc(@Param("classId") Long classId);

    @Query("SELECT cq FROM ClassQuiz cq " +
            "JOIN FETCH cq.classGroup cg " +
            "JOIN FETCH cg.lecturer " +
            "LEFT JOIN FETCH cq.quiz " +
            "JOIN cg.enrollments ce " +
            "WHERE ce.student.id = :studentId")
    List<ClassQuiz> findAssignmentsByStudentId(@Param("studentId") Long studentId);
}
