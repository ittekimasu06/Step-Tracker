package com.steptrack.dto;

import lombok.AllArgsConstructor;
import lombok.Data;

/**
 * Cặp access token (JWT ngắn hạn) và refresh token (dài hạn, thu hồi được) được cấp cùng
 * lúc ở mọi luồng đăng nhập/xác thực thành công - xem {@code AuthService#issueTokens}. Chỉ
 * là một carrier nội bộ giữa {@code AuthService} và các controller, không phải response
 * body trả thẳng ra ngoài (các controller tự trải hai field này vào {@link AuthResponse}).
 */
@Data
@AllArgsConstructor
public class AuthTokens {
    private String accessToken;
    private String refreshToken;
}
