package com.steptrack.service;

/**
 * Bọc bất kỳ cơ chế nào thực sự gửi email chứa mã xác minh. Cùng lý do như {@link
 * ConsultantAiClient} - một side effect thực sự, hướng ra bên ngoài được đặt sau một
 * interface để test suite có thể thay bằng stub thay vì gửi email thật khi chạy
 * {@code mvn verify}.
 */
public interface EmailService {
    void sendVerificationCode(String toEmail, String code);

    /** Thông báo best-effort gửi đến địa chỉ CŨ sau khi việc đổi email hoàn tất. */
    void sendEmailChangedNotice(String toOldEmail, String newEmail);

    /** Gửi cho người dùng đã yêu cầu đặt lại mật khẩu - dùng dòng subject khác với
     * {@link #sendVerificationCode} để email không bị hiểu nhầm thành lời nhắc xác minh
     * tài khoản trong khi thực chất là về việc đặt lại mật khẩu đã quên. */
    void sendPasswordResetCode(String toEmail, String code);
}
