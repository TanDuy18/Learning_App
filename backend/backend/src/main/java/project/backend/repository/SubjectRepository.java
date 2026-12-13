package project.backend.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import project.backend.entity.Subject;

@Repository
public interface SubjectRepository extends JpaRepository<Subject, Long> {
    // Chỉ cần extends JpaRepository là đã có sẵn hàm findById()
}
