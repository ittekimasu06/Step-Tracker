package com.steptrack;

import com.steptrack.dto.AuthResponse;
import com.steptrack.dto.RegisterRequest;
import com.steptrack.service.StubConsultantAiClient;
import com.steptrack.service.StubEmailService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.client.TestRestTemplate;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.test.context.ActiveProfiles;

import java.util.Map;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * Chạy endpoint /consultant/advice qua servlet container thực. Dùng {@link
 * StubConsultantAiClient} (được kích hoạt ở profile "test") thay vì Gemini API thật.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@ActiveProfiles("test")
class ConsultantFlowIntegrationTest {

    @Autowired
    private TestRestTemplate rest;

    private static String uniqueEmail() {
        return "user-" + UUID.randomUUID() + "@example.com";
    }

    private static String uniqueUsername() {
        return "user" + UUID.randomUUID().toString().replace("-", "").substring(0, 12);
    }

    // Chỉ đăng ký thôi thì không còn trả về token dùng được nữa, nên helper này thực hiện
    // luôn bước verify-email trước khi trả về token.
    private String registerAndGetToken() {
        String email = uniqueEmail();
        rest.postForEntity("/auth/register",
                RegisterRequest.builder()
                        .email(email).username(uniqueUsername())
                        .password("secret123").passwordConfirm("secret123").build(),
                AuthResponse.class);
        String code = StubEmailService.lastCodeFor(email);
        ResponseEntity<AuthResponse> verified = rest.postForEntity("/auth/verify-email",
                java.util.Map.of("email", email, "code", code), AuthResponse.class);
        return verified.getBody().getToken();
    }

    @Test
    void adviceRequiresAuthentication() {
        ResponseEntity<String> response = rest.postForEntity("/consultant/advice", null, String.class);
        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
    }

    @Test
    void brandNewUserGetsAdviceNotAnError() {
        String token = registerAndGetToken();
        HttpHeaders headers = new HttpHeaders();
        headers.setBearerAuth(token);

        ResponseEntity<Map> response = rest.exchange(
                "/consultant/advice", HttpMethod.POST, new HttpEntity<>(headers), Map.class);

        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);
        // Đoạn tổng quát đến từ AI (StubConsultantAiClient) được nối thêm 3 dòng chỉ số
        // tính toán thật ở ConsultantService#appendComputedMetrics - không còn bằng
        // nguyên văn CANNED_ADVICE nữa.
        String advice = (String) response.getBody().get("advice");
        assertThat(advice).startsWith(StubConsultantAiClient.CANNED_ADVICE);
        assertThat(advice)
                .contains("Water intake:")
                .contains("Rest time:")
                .contains("Exercise intensity:");
    }

    @Test
    void secondRequestWithinCooldownIsRejected() {
        String token = registerAndGetToken();
        HttpHeaders headers = new HttpHeaders();
        headers.setBearerAuth(token);

        ResponseEntity<String> first = rest.exchange(
                "/consultant/advice", HttpMethod.POST, new HttpEntity<>(headers), String.class);
        assertThat(first.getStatusCode()).isEqualTo(HttpStatus.OK);

        ResponseEntity<String> second = rest.exchange(
                "/consultant/advice", HttpMethod.POST, new HttpEntity<>(headers), String.class);
        assertThat(second.getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        assertThat(second.getBody()).contains("wait");
    }
}
