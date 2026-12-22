package com.steptrack.service;

/**
 * Ném bởi {@link AuthService#login} khi một email đã đăng nhập sai quá số lần cho phép
 * trong một khoảng thời gian ngắn. Khác với {@code BadCredentialsException} (sai mật khẩu
 * đúng ở lượt này), để {@code AuthController} có thể trả về 429 (Too Many Requests) kèm
 * thời gian còn lại phải chờ, thay vì một lỗi "sai thông tin đăng nhập" gây hiểu nhầm.
 */
public class LoginLockedException extends RuntimeException {
    public LoginLockedException(String message) {
        super(message);
    }
}
