package com.steptrack.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;
import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.UUID;

/**
 * Dữ liệu profile của một user. Dùng chung primary key với {@link User} - cột {@code id}
 * vừa là PK vừa là FK trỏ đến {@code users(id)}.
 */
@Entity
@Table(name = "user_profiles")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class UserProfile {

    @Id
    private UUID id;

    /**
     * Tên hiển thị duy nhất (không phân biệt hoa/thường - được đảm bảo bởi unique index
     * trên lower(username), chứ không chỉ trên cột thường). Bắt buộc phải có ngay lúc đăng
     * ký, khác với mọi field còn lại ở đây vốn được điền sau trong bước profile-setup.
     */
    @Column(unique = true)
    private String username;

    @Column(name = "full_name")
    private String fullName;

    @Column(length = 500)
    private String description;

    /**
     * Null (chưa từng chọn tường minh - mọi hàng có từ trước) hoặc chuỗi literal
     * "default" (chọn lại tường minh trong picker) đều có nghĩa là avatar dạng
     * gradient-chữ-cái-đầu (giao diện duy nhất của app trước khi field này tồn tại). Mọi
     * giá trị khác là một asset identifier đóng gói sẵn (tên file dưới assets/images/, ví
     * dụ "avatar_horse.png") để hiển thị thay thế. Picker luôn gửi chuỗi literal "default"
     * thay vì null cho lựa chọn đó, vì quy ước partial-update trong {@link
     * com.steptrack.service.ProfileService#saveProfile} coi field null trong request là
     * "không đổi", không phải "xóa giá trị này" - nếu không sẽ không có cách nào quay lại
     * avatar mặc định sau khi đã chọn một avatar thật.
     */
    @Column(name = "avatar_id")
    private String avatarId;

    @Column
    private Integer age;

    @Column(name = "weight_kg")
    private BigDecimal weightKg;

    @Column(name = "height_cm")
    private BigDecimal heightCm;

    @Column
    private String gender;

    @Builder.Default
    @Column(name = "profile_completed")
    private Boolean profileCompleted = false;

    @Column(name = "step_goal")
    private Integer stepGoal;

    @Column(name = "active_minutes_goal")
    private Integer activeMinutesGoal;

    @Column(name = "calorie_goal")
    private Integer calorieGoal;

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
