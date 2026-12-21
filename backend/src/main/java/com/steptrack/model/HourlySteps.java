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
 * Mỗi hàng ứng với một user, một ngày, một giờ trong ngày (0-23), lưu số bước và số phút
 * hoạt động của giờ đó. Chỉ giữ lại một khoảng thời gian gần nhất - xem
 * {@link com.steptrack.service.StepService#purgeOldHourlyData()} - client luôn gửi lên
 * tổng số liệu chính xác theo từng giờ, tương tự {@link DailySteps}.
 */
@Entity
@Table(name = "hourly_steps", uniqueConstraints = @UniqueConstraint(columnNames = {"user_id", "step_date", "hour_of_day"}))
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class HourlySteps {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(name = "step_date", nullable = false)
    private LocalDate stepDate;

    @Column(name = "hour_of_day", nullable = false)
    private Integer hourOfDay;

    @Builder.Default
    @Column(name = "step_count", nullable = false)
    private Integer stepCount = 0;

    @Builder.Default
    @Column(name = "active_minutes", nullable = false)
    private Integer activeMinutes = 0;

    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;

    @Column(name = "updated_at")
    private LocalDateTime updatedAt;

    @PrePersist
    protected void onCreate() {
        if (createdAt == null) {
            createdAt = LocalDateTime.now();
        }
        updatedAt = LocalDateTime.now();
    }

    @PreUpdate
    protected void onUpdate() {
        updatedAt = LocalDateTime.now();
    }
}
