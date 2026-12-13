package project.backend.repository;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import project.backend.entity.ClassGroup;
import project.backend.entity.User;

@Repository
public interface ClassGroupRepository extends JpaRepository<ClassGroup, Long> {

    // Sau này cần lấy danh sách lớp do 1 giảng viên tạo, bạn viết thêm hàm này:
    List<ClassGroup> findByLecturerIdOrderByCreatedAtDesc(Long lecturerId);
}
