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
