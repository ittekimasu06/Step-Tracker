package com.steptrack;

import com.steptrack.dto.AuthResponse;
import com.steptrack.dto.LoginRequest;
import com.steptrack.dto.RegisterRequest;
import com.steptrack.dto.UserProfileRequest;
import com.steptrack.dto.UserProfileResponse;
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

import java.math.BigDecimal;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * Chạy API qua servlet container thực để {@code server.servlet.context-path=/api}
 * được thực thi từ đầu đến cuối (end to end) - đây chính là nơi mà các security path
 * matcher trước đây đã bị sai.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@ActiveProfiles("test")
class AuthFlowIntegrationTest {

    @Autowired
    private TestRestTemplate rest;

    private static String uniqueEmail() {
        return "user-" + UUID.randomUUID() + "@example.com";
    }

    private static String uniqueUsername() {
        return "user" + UUID.randomUUID().toString().replace("-", "").substring(0, 12);
    }

    private static HttpEntity<Void> bearer(String token) {
        HttpHeaders headers = new HttpHeaders();
        headers.setBearerAuth(token);
        return new HttpEntity<>(headers);
    }

    /**
     * Đăng ký, sau đó thực hiện ngay bước verify-email (đọc lại code từ
     * {@link StubEmailService} giống như cách người dùng thật đọc nó từ email của họ),
     * và trả về token có thể dùng được - chỉ đăng ký thôi thì không còn trả về token nữa.
     */
    private String registerAndVerify(String email, String username) {
        rest.postForEntity("/auth/register",
                RegisterRequest.builder()
                        .email(email).username(username)
                        .password("secret123").passwordConfirm("secret123").build(),
                AuthResponse.class);
        String code = StubEmailService.lastCodeFor(email);
        ResponseEntity<AuthResponse> verified = rest.postForEntity("/auth/verify-email",
                java.util.Map.of("email", email, "code", code), AuthResponse.class);
        return verified.getBody().getToken();
    }

    @Test
    void healthEndpointIsPublic() {
        ResponseEntity<String> response = rest.getForEntity("/health", String.class);

        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(response.getBody()).contains("UP");
    }

    @Test
    void registerRequiresVerificationAndIsPublic() {
        String email = uniqueEmail();
        RegisterRequest request = RegisterRequest.builder()
                .email(email)
                .username(uniqueUsername())
                .password("secret123")
                .passwordConfirm("secret123")
                .build();

        ResponseEntity<AuthResponse> response =
                rest.postForEntity("/auth/register", request, AuthResponse.class);

        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        assertThat(response.getBody()).isNotNull();
        // Chưa có session dùng được - việc verify email mới là bước cấp token (xem
        // EmailVerificationFlowIntegrationTest).
        assertThat(response.getBody().getToken()).isNull();
        assertThat(response.getBody().isRequiresVerification()).isTrue();
        assertThat(response.getBody().getEmail()).isEqualTo(email);
    }

    @Test
    void registerRejectsMismatchedPasswordConfirmation() {
        RegisterRequest request = RegisterRequest.builder()
                .email(uniqueEmail())
                .username(uniqueUsername())
                .password("secret123")
                .passwordConfirm("something-else")
                .build();

        ResponseEntity<AuthResponse> response =
                rest.postForEntity("/auth/register", request, AuthResponse.class);

        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
    }

    @Test
    void registerRejectsDuplicateEmail() {
        String email = uniqueEmail();
        RegisterRequest request = RegisterRequest.builder()
                .email(email)
                .username(uniqueUsername())
                .password("secret123")
                .passwordConfirm("secret123")
                .build();

        rest.postForEntity("/auth/register", request, AuthResponse.class);
        ResponseEntity<AuthResponse> duplicate =
                rest.postForEntity("/auth/register", request, AuthResponse.class);

        assertThat(duplicate.getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
    }

    @Test
    void loginSucceedsWithCorrectPasswordAndFailsWithWrongOne() {
        String email = uniqueEmail();
        registerAndVerify(email, uniqueUsername());

        ResponseEntity<AuthResponse> ok = rest.postForEntity("/auth/login",
                LoginRequest.builder().email(email).password("secret123").build(),
                AuthResponse.class);
        assertThat(ok.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(ok.getBody()).isNotNull();
        assertThat(ok.getBody().getToken()).isNotBlank();

        ResponseEntity<AuthResponse> denied = rest.postForEntity("/auth/login",
                LoginRequest.builder().email(email).password("wrong-password").build(),
                AuthResponse.class);
        assertThat(denied.getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
    }

    @Test
    void forgotPasswordReturnsGenericSuccessEvenForUnknownEmail() {
        ResponseEntity<AuthResponse> response = rest.postForEntity(
                "/auth/forgot-password", java.util.Map.of("email", uniqueEmail()), AuthResponse.class);

        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(response.getBody().getMessage()).contains("a reset code has been sent");
    }

    @Test
    void resetPasswordChangesPasswordAndAllowsLoginWithNewOne() {
        String email = uniqueEmail();
        registerAndVerify(email, uniqueUsername());

        rest.postForEntity("/auth/forgot-password", java.util.Map.of("email", email), AuthResponse.class);
        String code = StubEmailService.lastCodeFor(email);

        ResponseEntity<AuthResponse> reset = rest.postForEntity("/auth/reset-password",
                java.util.Map.of(
                        "email", email, "code", code,
                        "newPassword", "newSecret456", "newPasswordConfirm", "newSecret456"),
                AuthResponse.class);
        assertThat(reset.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(reset.getBody().getToken()).isNotBlank();

        ResponseEntity<AuthResponse> oldPasswordLogin = rest.postForEntity("/auth/login",
                LoginRequest.builder().email(email).password("secret123").build(), AuthResponse.class);
        assertThat(oldPasswordLogin.getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);

        ResponseEntity<AuthResponse> newPasswordLogin = rest.postForEntity("/auth/login",
                LoginRequest.builder().email(email).password("newSecret456").build(), AuthResponse.class);
        assertThat(newPasswordLogin.getStatusCode()).isEqualTo(HttpStatus.OK);
    }

    @Test
    void resetPasswordRejectsIncorrectCode() {
        String email = uniqueEmail();
        registerAndVerify(email, uniqueUsername());
        rest.postForEntity("/auth/forgot-password", java.util.Map.of("email", email), AuthResponse.class);

        ResponseEntity<AuthResponse> response = rest.postForEntity("/auth/reset-password",
                java.util.Map.of(
                        "email", email, "code", "000000",
                        "newPassword", "newSecret456", "newPasswordConfirm", "newSecret456"),
                AuthResponse.class);

        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
    }

    @Test
    void resetPasswordRejectsMismatchedConfirmation() {
        String email = uniqueEmail();
        registerAndVerify(email, uniqueUsername());
        rest.postForEntity("/auth/forgot-password", java.util.Map.of("email", email), AuthResponse.class);
        String code = StubEmailService.lastCodeFor(email);

        ResponseEntity<AuthResponse> response = rest.postForEntity("/auth/reset-password",
                java.util.Map.of(
                        "email", email, "code", code,
                        "newPassword", "newSecret456", "newPasswordConfirm", "somethingElse"),
                AuthResponse.class);

        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
    }

    @Test
    void profileRequiresAuthentication() {
        ResponseEntity<String> anonymous = rest.getForEntity("/profile", String.class);
        assertThat(anonymous.getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);

        ResponseEntity<String> badToken = rest.exchange(
                "/profile", HttpMethod.GET, bearer("not-a-real-token"), String.class);
        assertThat(badToken.getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
    }

    @Test
    void profileCanBeUpdatedAndReadBackWithToken() {
        String email = uniqueEmail();
        String token = registerAndVerify(email, uniqueUsername());

        ResponseEntity<UserProfileResponse> initial = rest.exchange(
                "/profile", HttpMethod.GET, bearer(token), UserProfileResponse.class);
        assertThat(initial.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(initial.getBody().getProfileCompleted()).isFalse();
        assertThat(initial.getBody().getEmail()).isEqualTo(email);

        HttpHeaders headers = new HttpHeaders();
        headers.setBearerAuth(token);
        UserProfileRequest update = UserProfileRequest.builder()
                .fullName("Ada Lovelace")
                .age(36)
                .weightKg(new BigDecimal("62.50"))
                .heightCm(new BigDecimal("168.00"))
                .gender("female")
                .profileCompleted(true)
                .stepGoal(8000)
                .activeMinutesGoal(60)
                .calorieGoal(650)
                .build();

        ResponseEntity<UserProfileResponse> updated = rest.exchange(
                "/profile", HttpMethod.PUT, new HttpEntity<>(update, headers),
                UserProfileResponse.class);
        assertThat(updated.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(updated.getBody().getFullName()).isEqualTo("Ada Lovelace");
        assertThat(updated.getBody().getProfileCompleted()).isTrue();

        // Dữ liệu cập nhật phải được lưu và đọc lại đúng từ database (round trip).
        ResponseEntity<UserProfileResponse> reread = rest.exchange(
                "/profile", HttpMethod.GET, bearer(token), UserProfileResponse.class);
        assertThat(reread.getBody().getFullName()).isEqualTo("Ada Lovelace");
        assertThat(reread.getBody().getAge()).isEqualTo(36);
        assertThat(reread.getBody().getWeightKg()).isEqualByComparingTo("62.50");
        assertThat(reread.getBody().getHeightCm()).isEqualByComparingTo("168.00");
        assertThat(reread.getBody().getGender()).isEqualTo("female");
        assertThat(reread.getBody().getProfileCompleted()).isTrue();
        assertThat(reread.getBody().getStepGoal()).isEqualTo(8000);
        assertThat(reread.getBody().getActiveMinutesGoal()).isEqualTo(60);
        assertThat(reread.getBody().getCalorieGoal()).isEqualTo(650);
    }

    @Test
    void unsetGoalsDefaultToNullNotZero() {
        String token = registerAndVerify(uniqueEmail(), uniqueUsername());

        ResponseEntity<UserProfileResponse> response = rest.exchange(
                "/profile", HttpMethod.GET, bearer(token), UserProfileResponse.class);

        assertThat(response.getBody().getStepGoal()).isNull();
        assertThat(response.getBody().getActiveMinutesGoal()).isNull();
        assertThat(response.getBody().getCalorieGoal()).isNull();
    }

    @Test
    void goalsCanBeUpdatedIndependentlyOfProfileFields() {
        String token = registerAndVerify(uniqueEmail(), uniqueUsername());

        HttpHeaders headers = new HttpHeaders();
        headers.setBearerAuth(token);
        rest.exchange("/profile", HttpMethod.PUT,
                new HttpEntity<>(UserProfileRequest.builder().fullName("Grace Hopper").build(), headers),
                UserProfileResponse.class);

        ResponseEntity<UserProfileResponse> goalsOnly = rest.exchange("/profile", HttpMethod.PUT,
                new HttpEntity<>(UserProfileRequest.builder().stepGoal(9000).build(), headers),
                UserProfileResponse.class);

        assertThat(goalsOnly.getBody().getStepGoal()).isEqualTo(9000);
        assertThat(goalsOnly.getBody().getFullName()).isEqualTo("Grace Hopper");
    }

    @Test
    void oneUsersTokenNeverExposesAnotherUsersProfile() {
        String tokenA = registerAndVerify(uniqueEmail(), uniqueUsername());

        String emailB = uniqueEmail();
        String tokenB = registerAndVerify(emailB, uniqueUsername());

        HttpHeaders headers = new HttpHeaders();
        headers.setBearerAuth(tokenA);
        rest.exchange("/profile", HttpMethod.PUT,
                new HttpEntity<>(UserProfileRequest.builder().fullName("User A").build(), headers),
                UserProfileResponse.class);

        ResponseEntity<UserProfileResponse> profileB = rest.exchange(
                "/profile", HttpMethod.GET, bearer(tokenB), UserProfileResponse.class);

        assertThat(profileB.getBody().getEmail()).isEqualTo(emailB);
        assertThat(profileB.getBody().getFullName()).isNull();
    }

    @Test
    void deletedAccountCanNoLongerAuthenticateEvenWithItsOldToken() {
        String email = uniqueEmail();
        String token = registerAndVerify(email, uniqueUsername());

        ResponseEntity<Void> deleted = rest.exchange(
                "/profile", HttpMethod.DELETE, bearer(token), Void.class);
        assertThat(deleted.getStatusCode()).isEqualTo(HttpStatus.NO_CONTENT);

        // JWT vẫn còn đúng định dạng và chưa hết hạn, nhưng tài khoản phía sau nó đã bị xóa.
        ResponseEntity<String> afterDelete = rest.exchange(
                "/profile", HttpMethod.GET, bearer(token), String.class);
        assertThat(afterDelete.getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);

        // Email này được tự do đăng ký lại.
        ResponseEntity<AuthResponse> reRegistered = rest.postForEntity("/auth/register",
                RegisterRequest.builder()
                        .email(email).username(uniqueUsername()).password("secret123").passwordConfirm("secret123").build(),
                AuthResponse.class);
        assertThat(reRegistered.getStatusCode()).isEqualTo(HttpStatus.CREATED);
    }

    @Test
    void registerRequiresUsername() {
        RegisterRequest request = RegisterRequest.builder()
                .email(uniqueEmail())
                .password("secret123")
                .passwordConfirm("secret123")
                .build();

        ResponseEntity<AuthResponse> response =
                rest.postForEntity("/auth/register", request, AuthResponse.class);

        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
    }

    @Test
    void registerRejectsDuplicateUsernameCaseInsensitively() {
        String username = uniqueUsername();
        rest.postForEntity("/auth/register", RegisterRequest.builder()
                        .email(uniqueEmail()).username(username)
                        .password("secret123").passwordConfirm("secret123").build(),
                AuthResponse.class);

        ResponseEntity<AuthResponse> duplicate = rest.postForEntity("/auth/register",
                RegisterRequest.builder()
                        .email(uniqueEmail()).username(username.toUpperCase())
                        .password("secret123").passwordConfirm("secret123").build(),
                AuthResponse.class);

        assertThat(duplicate.getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
    }

    @Test
    void registeredUsernameIsReturnedOnProfile() {
        String username = uniqueUsername();
        String token = registerAndVerify(uniqueEmail(), username);

        ResponseEntity<UserProfileResponse> profile = rest.exchange(
                "/profile", HttpMethod.GET, bearer(token), UserProfileResponse.class);
        assertThat(profile.getBody().getUsername()).isEqualTo(username);
    }

    @Test
    void changingUsernameToOneAlreadyTakenIsRejected() {
        String takenUsername = uniqueUsername();
        rest.postForEntity("/auth/register", RegisterRequest.builder()
                        .email(uniqueEmail()).username(takenUsername)
                        .password("secret123").passwordConfirm("secret123").build(),
                AuthResponse.class);

        String token = registerAndVerify(uniqueEmail(), uniqueUsername());

        HttpHeaders headers = new HttpHeaders();
        headers.setBearerAuth(token);
        ResponseEntity<String> response = rest.exchange("/profile", HttpMethod.PUT,
                new HttpEntity<>(UserProfileRequest.builder().username(takenUsername).build(), headers),
                String.class);

        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        assertThat(response.getBody()).contains("Username already taken");
    }

    @Test
    void descriptionAndAvatarIdRoundTripCorrectly() {
        String token = registerAndVerify(uniqueEmail(), uniqueUsername());

        HttpHeaders headers = new HttpHeaders();
        headers.setBearerAuth(token);
        rest.exchange("/profile", HttpMethod.PUT,
                new HttpEntity<>(UserProfileRequest.builder()
                        .description("Hi, I like walking!").avatarId("avatar_horse.png").build(), headers),
                UserProfileResponse.class);

        ResponseEntity<UserProfileResponse> reread = rest.exchange(
                "/profile", HttpMethod.GET, bearer(token), UserProfileResponse.class);
        assertThat(reread.getBody().getDescription()).isEqualTo("Hi, I like walking!");
        assertThat(reread.getBody().getAvatarId()).isEqualTo("avatar_horse.png");
    }
}
