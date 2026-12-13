package project.backend.repository;

import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import project.backend.entity.ClassEnrollment;

public interface ClassEnrollmentRepository extends JpaRepository<ClassEnrollment, Long> {
    // Kiểm tra xem email này đã có trong lớp chưa để tránh thêm trùng
    boolean existsByClassGroupIdAndEmail(Long classGroupId, String email);
    List<ClassEnrollment> findByClassGroupId(Long classId);
}
