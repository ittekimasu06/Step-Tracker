package com.steptrack.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.UUID;

/**
 * Một phiên đăng nhập dài hạn, dùng để cấp lại access token (JWT) mới mà không bắt người
 * dùng đăng nhập lại - xem {@link com.steptrack.service.AuthService#refreshAccessToken}.
 * Chỉ lưu {@code tokenHash} (SHA-256 của giá trị thật gửi cho client), không bao giờ lưu
 * giá trị thô - cùng nguyên tắc như mật khẩu được băm bằng BCrypt, để một bản sao database
 * bị lộ không đủ để kẻ tấn công tự cấp access token mới cho tài khoản người khác. Xóa một
 * hàng ở đây (qua {@code deleteByTokenHash}/{@code deleteByUserId}) chính là cách thu hồi
 * phiên đó - không có cột trạng thái "revoked" riêng vì che giấu sự tồn tại là đủ.
 */
@Entity
@Table(name = "refresh_tokens")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class RefreshToken {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(name = "token_hash", nullable = false, unique = true)
    private String tokenHash;

    @Column(name = "expires_at", nullable = false)
    private LocalDateTime expiresAt;

    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;

    @PrePersist
    protected void onCreate() {
        if (createdAt == null) {
            createdAt = LocalDateTime.now();
        }
    }
}
