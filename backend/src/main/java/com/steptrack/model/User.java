package com.steptrack.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;
import java.time.LocalDateTime;
import java.util.UUID;

@Entity
@Table(name = "users")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class User {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(unique = true, nullable = false)
    private String email;

    @Column(nullable = false)
    private String passwordHash;

    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;

    @Column(name = "updated_at")
    private LocalDateTime updatedAt;

    /**
     * True khi chủ tài khoản đã chứng minh họ kiểm soát {@link #email} - qua mã OTP (đăng ký
     * bằng email/password, xem {@code AuthService.verifyEmail}) hoặc ngầm định (đăng nhập
     * Google, vì Google đã xác thực email từ phía họ). Mặc định là true để bất kỳ nơi nào
     * dùng builder mà không set giá trị này tường minh (từ giờ không nên có) sẽ fail open
     * thay vì khóa account - hành vi false-mặc-định thật sự cho đăng ký email/password mới
     * được set tường minh trong {@code AuthService.register}.
     */
    @Builder.Default
    @Column(name = "email_verified", nullable = false)
    private Boolean emailVerified = true;

    /** Null trừ khi đang trong khoảng thời gian giữa lúc đăng ký và lúc xác thực. */
    @Column(name = "verification_code", length = 6)
    private String verificationCode;

    @Column(name = "verification_code_expires_at")
    private LocalDateTime verificationCodeExpiresAt;

    /**
     * Địa chỉ mới mà một user đã đăng nhập yêu cầu đổi sang, đang chờ xác nhận OTP (xem
     * {@code AuthService.requestEmailChange}/{@code confirmEmailChange}) - tái sử dụng
     * {@link #verificationCode}/{@link #verificationCodeExpiresAt} để lưu mã thay vì thêm
     * cột mới, vì xác thực-đăng-ký và đổi-email loại trừ lẫn nhau trên cùng một account.
     * Null trừ khi đang giữa luồng xử lý.
     *
     * <p>Quên mật khẩu (xem {@code AuthService.requestPasswordReset}/{@code resetPassword})
     * cũng tái sử dụng hai cột mã này, với cùng lý do - một user đã đăng xuất đang reset mật
     * khẩu và một user đã đăng nhập đang giữa luồng đổi email loại trừ lẫn nhau trong thực tế.
     */
    @Column(name = "pending_email")
    private String pendingEmail;

    @PrePersist
    protected void onCreate() {
        createdAt = LocalDateTime.now();
        updatedAt = LocalDateTime.now();
    }

    @PreUpdate
    protected void onUpdate() {
        updatedAt = LocalDateTime.now();
    }
}
