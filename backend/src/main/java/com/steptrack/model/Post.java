package com.steptrack.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.UUID;

/**
 * Một bản chụp (snapshot) cố định tiến độ của một user tại {@code postDate}, được chia sẻ
 * lên feed Connect của bạn bè. Cố ý lưu cả tử số ({@code stepCount}/{@code
 * activeMinutes}/{@code calorieCount}) lẫn mẫu số ({@code stepGoal}/{@code
 * activeMinutesGoal}/{@code calorieGoal}) đúng tại thời điểm chia sẻ, thay vì tham chiếu
 * trực tiếp đến hàng {@link DailySteps} của ngày đó và goal hiện tại trong profile - việc
 * đổi goal sau đó, hoặc đi thêm bước trong cùng ngày, không được âm thầm làm thay đổi một
 * post đã chia sẻ (xem {@code PostService.createPost}).
 */
@Entity
@Table(name = "posts")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Post {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(name = "post_date", nullable = false)
    private LocalDate postDate;

    @Column(name = "step_count", nullable = false)
    private Integer stepCount;

    @Column(name = "step_goal", nullable = false)
    private Integer stepGoal;

    @Column(name = "active_minutes", nullable = false)
    private Integer activeMinutes;

    @Column(name = "active_minutes_goal", nullable = false)
    private Integer activeMinutesGoal;

    @Column(name = "calorie_count", nullable = false)
    private Integer calorieCount;

    @Column(name = "calorie_goal", nullable = false)
    private Integer calorieGoal;

    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;

    @PrePersist
    protected void onCreate() {
        if (createdAt == null) {
            createdAt = LocalDateTime.now();
        }
    }
}
