package com.steptrack.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * {@code refreshToken} không bắt buộc - một client cũ (trước khi tính năng refresh token
 * tồn tại) hoặc một phiên đã mất token cục bộ vẫn phải đăng xuất được, chỉ là không thu hồi
 * được gì ở phía server trong trường hợp đó. Xem {@code AuthController#logout}.
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class LogoutRequest {
    private String refreshToken;
}
