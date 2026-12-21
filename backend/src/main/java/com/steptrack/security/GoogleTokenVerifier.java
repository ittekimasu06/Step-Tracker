package com.steptrack.security;

import com.google.api.client.googleapis.auth.oauth2.GoogleIdToken;
import com.google.api.client.googleapis.auth.oauth2.GoogleIdTokenVerifier;
import com.google.api.client.http.javanet.NetHttpTransport;
import com.google.api.client.json.gson.GsonFactory;
import jakarta.annotation.PostConstruct;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.security.GeneralSecurityException;
import java.util.Arrays;
import java.util.List;

/**
 * Xác thực các Google ID token được cấp cho OAuth client của app này.
 *
 * <p>App Flutter nhận một token có claim {@code aud} là client ID của nền tảng mà nó
 * đăng nhập từ đó (Android, iOS và Web mỗi nền tảng có một client ID riêng), vì vậy mọi
 * client ID mà app phát hành kèm theo đều phải được liệt kê trong {@code app.google.client-ids}.
 */
@Component
public class GoogleTokenVerifier {

    private static final Logger logger = LoggerFactory.getLogger(GoogleTokenVerifier.class);

    @Value("${app.google.client-ids:}")
    private String clientIdsProperty;

    private GoogleIdTokenVerifier verifier;

    @PostConstruct
    void init() {
        List<String> audiences = Arrays.stream(clientIdsProperty.split(","))
                .map(String::trim)
                .filter(s -> !s.isEmpty())
                .toList();

        if (audiences.isEmpty()) {
            logger.warn("app.google.client-ids is not set - Google sign-in will be rejected until it is configured");
            return;
        }

        verifier = new GoogleIdTokenVerifier.Builder(new NetHttpTransport(), GsonFactory.getDefaultInstance())
                .setAudience(audiences)
                .build();
        logger.info("Google ID token verification enabled for {} client ID(s)", audiences.size());
    }

    /**
     * Xác thực một Google ID token và trả về địa chỉ email đã được xác minh.
     *
     * @param idToken token do client cung cấp
     * @return địa chỉ email đã được xác minh
     * @throws IllegalArgumentException nếu token bị thiếu, không hợp lệ, hoặc không mang email đã xác minh
     * @throws IllegalStateException    nếu Google sign-in chưa được cấu hình trên server này
     */
    public String verifyAndExtractEmail(String idToken) {
        if (idToken == null || idToken.isBlank()) {
            throw new IllegalArgumentException("ID token cannot be empty");
        }
        if (verifier == null) {
            throw new IllegalStateException("Google sign-in is not configured on this server");
        }

        GoogleIdToken token;
        try {
            token = verifier.verify(idToken);
        } catch (GeneralSecurityException | IOException e) {
            logger.error("Could not verify Google ID token", e);
            throw new IllegalArgumentException("Could not verify Google ID token");
        }

        if (token == null) {
            throw new IllegalArgumentException("Invalid Google ID token");
        }

        GoogleIdToken.Payload payload = token.getPayload();
        String email = payload.getEmail();
        if (email == null || email.isBlank()) {
            throw new IllegalArgumentException("Google ID token does not contain an email");
        }
        if (!Boolean.TRUE.equals(payload.getEmailVerified())) {
            throw new IllegalArgumentException("Google account email is not verified");
        }

        logger.debug("Verified Google token for {}", email);
        return email;
    }
}
