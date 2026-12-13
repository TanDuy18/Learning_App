package project.backend.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import java.time.LocalDateTime;

@Entity
@Getter
@Setter
@NoArgsConstructor
@Table(name = "class_enrollments", uniqueConstraints = {
    @UniqueConstraint(columnNames = {"class_group_id", "email"})
})
public class ClassEnrollment {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "class_group_id", nullable = false)
    private ClassGroup classGroup;

    // Lưu email trước (để add những người chưa có tài khoản)
    @Column(nullable = false)
    private String email;

    // Khi user đăng nhập bằng Google, hệ thống sẽ tự map User vào đây (có thể null lúc mới invite)
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "student_id")
    private User student;

    @Column(name = "joined_at")
    private LocalDateTime joinedAt = LocalDateTime.now();
}
