package com.steptrack.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class AuthResponse {

    private String token;

    /**
     * Chỉ có ở các response cấp token mới (login, verify-email, reset-password, Google,
     * refresh...) - dùng để xin access token mới qua {@code POST /auth/refresh} mà không
     * cần đăng nhập lại khi access token hết hạn (ngắn hạn, xem {@code jwt.expiration}).
     */
    private String refreshToken;

    private String email;
    private String message;

    /**
     * True trong response của register (chưa có token - xem {@code AuthService.register})
     * và trong response của login bị từ chối cụ thể vì email chưa xác thực ({@code
     * EmailNotVerifiedException}, HTTP 403) - một flag duy nhất mà Flutter client kiểm tra
     * bất kể do call nào tạo ra, để điều hướng sang màn hình xác thực.
     */
    @Builder.Default
    private boolean requiresVerification = false;
}
