package com.steptrack.service;

import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;

import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Thay thế {@link SesEmailService} ở profile {@code test} để các integration test không bao
 * giờ gửi email thật. Ghi lại code gần nhất đã gửi cho mỗi địa chỉ để test có thể đọc lại và
 * gọi endpoint verify thật, thay vì phải kiểm tra một inbox thật.
 */
@Service
@Profile("test")
public class StubEmailService implements EmailService {

    private static final Map<String, String> lastCodeByEmail = new ConcurrentHashMap<>();
    private static final Map<String, String> lastChangeNoticeNewEmailByOldEmail = new ConcurrentHashMap<>();

    public static String lastCodeFor(String email) {
        return lastCodeByEmail.get(email);
    }

    public static String lastChangeNoticeFor(String oldEmail) {
        return lastChangeNoticeNewEmailByOldEmail.get(oldEmail);
    }

    @Override
    public void sendVerificationCode(String toEmail, String code) {
        lastCodeByEmail.put(toEmail, code);
    }

    @Override
    public void sendEmailChangedNotice(String toOldEmail, String newEmail) {
        lastChangeNoticeNewEmailByOldEmail.put(toOldEmail, newEmail);
    }

    @Override
    public void sendPasswordResetCode(String toEmail, String code) {
        lastCodeByEmail.put(toEmail, code);
    }
}
