package com.steptrack.service;

/**
 * Được ném bởi {@link AuthService#login} khi mật khẩu đúng nhưng email của tài khoản
 * chưa từng được xác minh - khác với {@code BadCredentialsException} (sai email/mật khẩu)
 * để {@code AuthController} có thể phân biệt hai trường hợp và điều hướng client đến
 * màn hình xác minh thay vì hiển thị lỗi "invalid credentials" chung chung.
 */
public class EmailNotVerifiedException extends RuntimeException {
    public EmailNotVerifiedException(String message) {
        super(message);
    }
}
