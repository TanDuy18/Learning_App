package project.backend.repository;

import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import project.backend.entity.ClassQuiz;
import java.util.List;

public interface ClassQuizRepository extends JpaRepository<ClassQuiz, Long> {
    
    // Lấy danh sách bài giao của lớp, lấy luôn thông tin Đề thi (Quiz) để tránh N+1
    @EntityGraph(attributePaths = {"quiz"})
    List<ClassQuiz> findByClassGroupIdOrderByStartTimeDesc(Long classGroupId);
}
