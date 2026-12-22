package com.steptrack.controller;

import com.steptrack.dto.AuthResponse;
import com.steptrack.dto.AuthTokens;
import com.steptrack.dto.ForgotPasswordRequest;
import com.steptrack.dto.GoogleAuthRequest;
import com.steptrack.dto.LoginRequest;
import com.steptrack.dto.LogoutRequest;
import com.steptrack.dto.RefreshTokenRequest;
import com.steptrack.dto.RegisterRequest;
import com.steptrack.dto.ResendVerificationRequest;
import com.steptrack.dto.ResetPasswordRequest;
import com.steptrack.dto.VerifyEmailRequest;
import com.steptrack.security.GoogleTokenVerifier;
import com.steptrack.service.AuthService;
import com.steptrack.service.EmailNotVerifiedException;
import com.steptrack.service.LoginLockedException;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/auth")
@RequiredArgsConstructor
public class AuthController {

    private static final Logger logger = LoggerFactory.getLogger(AuthController.class);

    private final AuthService authService;
    private final GoogleTokenVerifier googleTokenVerifier;

    @PostMapping("/register")
    public ResponseEntity<AuthResponse> register(@Valid @RequestBody RegisterRequest request) {
        try {
            authService.register(request);
            logger.info("User registered, pending verification: {}", request.getEmail());
            return ResponseEntity.status(HttpStatus.CREATED)
                    .body(AuthResponse.builder()
                            .email(request.getEmail())
                            .message("Verification code sent to your email")
                            .requiresVerification(true)
                            .build());
        } catch (IllegalArgumentException e) {
            logger.warn("Registration failed: {}", e.getMessage());
            return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(AuthResponse.builder()
                            .message(e.getMessage())
                            .build());
        } catch (Exception e) {
            logger.error("Unexpected error during registration", e);
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body(AuthResponse.builder()
                            .message("Registration failed")
                            .build());
        }
    }

    @PostMapping("/login")
    public ResponseEntity<AuthResponse> login(@Valid @RequestBody LoginRequest request) {
        try {
            AuthTokens tokens = authService.login(request);
            logger.info("User logged in successfully: {}", request.getEmail());
            return ResponseEntity.ok(AuthResponse.builder()
                    .token(tokens.getAccessToken())
                    .refreshToken(tokens.getRefreshToken())
                    .email(request.getEmail())
                    .message("Login successful")
                    .build());
        } catch (BadCredentialsException e) {
            logger.warn("Login failed for email: {}", request.getEmail());
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(AuthResponse.builder()
                            .message("Invalid credentials")
                            .build());
        } catch (EmailNotVerifiedException e) {
            logger.warn("Login blocked, email not verified: {}", request.getEmail());
            return ResponseEntity.status(HttpStatus.FORBIDDEN)
                    .body(AuthResponse.builder()
                            .email(request.getEmail())
                            .message(e.getMessage())
                            .requiresVerification(true)
                            .build());
        } catch (LoginLockedException e) {
            logger.warn("Login blocked, too many failed attempts: {}", request.getEmail());
            return ResponseEntity.status(HttpStatus.TOO_MANY_REQUESTS)
                    .body(AuthResponse.builder()
                            .message(e.getMessage())
                            .build());
        } catch (Exception e) {
            logger.error("Unexpected error during login", e);
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body(AuthResponse.builder()
                            .message("Login failed")
                            .build());
        }
    }

    @PostMapping("/verify-email")
    public ResponseEntity<AuthResponse> verifyEmail(@Valid @RequestBody VerifyEmailRequest request) {
        try {
            AuthTokens tokens = authService.verifyEmail(request.getEmail(), request.getCode());
            logger.info("Email verified: {}", request.getEmail());
            return ResponseEntity.ok(AuthResponse.builder()
                    .token(tokens.getAccessToken())
                    .refreshToken(tokens.getRefreshToken())
                    .email(request.getEmail())
                    .message("Email verified")
                    .build());
        } catch (IllegalArgumentException e) {
            logger.warn("Email verification failed for {}: {}", request.getEmail(), e.getMessage());
            return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(AuthResponse.builder()
                            .message(e.getMessage())
                            .build());
        } catch (Exception e) {
            logger.error("Unexpected error during email verification", e);
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body(AuthResponse.builder()
                            .message("Verification failed")
                            .build());
        }
    }

    @PostMapping("/resend-verification")
    public ResponseEntity<AuthResponse> resendVerification(@Valid @RequestBody ResendVerificationRequest request) {
        try {
            authService.resendVerificationCode(request.getEmail());
            return ResponseEntity.ok(AuthResponse.builder()
                    .email(request.getEmail())
                    .message("Verification code resent")
                    .requiresVerification(true)
                    .build());
        } catch (IllegalArgumentException e) {
            logger.warn("Resend verification failed for {}: {}", request.getEmail(), e.getMessage());
            return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(AuthResponse.builder()
                            .message(e.getMessage())
                            .build());
        } catch (Exception e) {
            logger.error("Unexpected error during resend verification", e);
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body(AuthResponse.builder()
                            .message("Could not resend code")
                            .build());
        }
    }

    /**
     * Luôn trả về 200 với cùng một thông báo chung, bất kể email trong [request] đã đăng ký
     * hay đang trong thời gian cooldown - xem {@link AuthService#requestPasswordReset}.
     */
    @PostMapping("/forgot-password")
    public ResponseEntity<AuthResponse> forgotPassword(@Valid @RequestBody ForgotPasswordRequest request) {
        authService.requestPasswordReset(request.getEmail());
        logger.info("Password reset requested for: {}", request.getEmail());
        return ResponseEntity.ok(AuthResponse.builder()
                .email(request.getEmail())
                .message("If an account exists for this email, a reset code has been sent")
                .build());
    }

    @PostMapping("/reset-password")
    public ResponseEntity<AuthResponse> resetPassword(@Valid @RequestBody ResetPasswordRequest request) {
        try {
            AuthTokens tokens = authService.resetPassword(
                    request.getEmail(), request.getCode(), request.getNewPassword(), request.getNewPasswordConfirm());
            logger.info("Password reset completed for: {}", request.getEmail());
            return ResponseEntity.ok(AuthResponse.builder()
                    .token(tokens.getAccessToken())
                    .refreshToken(tokens.getRefreshToken())
                    .email(request.getEmail())
                    .message("Password reset successful")
                    .build());
        } catch (IllegalArgumentException e) {
            logger.warn("Password reset failed for {}: {}", request.getEmail(), e.getMessage());
            return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(AuthResponse.builder()
                            .message(e.getMessage())
                            .build());
        } catch (Exception e) {
            logger.error("Unexpected error during password reset", e);
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body(AuthResponse.builder()
                            .message("Password reset failed")
                            .build());
        }
    }

    @PostMapping("/google")
    public ResponseEntity<AuthResponse> loginWithGoogle(@Valid @RequestBody GoogleAuthRequest request) {
        try {
            if (request.getIdToken() == null || request.getIdToken().isEmpty()) {
                return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(AuthResponse.builder()
                            .message("ID token is required")
                            .build());
            }

            String email = googleTokenVerifier.verifyAndExtractEmail(request.getIdToken());

            AuthTokens tokens = authService.loginWithGoogle(email);

            return ResponseEntity.ok(AuthResponse.builder()
                    .token(tokens.getAccessToken())
                    .refreshToken(tokens.getRefreshToken())
                    .email(email)
                    .message("Google login successful")
                    .build());
        } catch (IllegalArgumentException e) {
            logger.warn("Google authentication failed: {}", e.getMessage());
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(AuthResponse.builder()
                            .message(e.getMessage())
                            .build());
        } catch (IllegalStateException e) {
            logger.error("Google sign-in is not configured: {}", e.getMessage());
            return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE)
                    .body(AuthResponse.builder()
                            .message(e.getMessage())
                            .build());
        } catch (Exception e) {
            logger.error("Unexpected error during Google authentication", e);
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body(AuthResponse.builder()
                            .message("Google authentication failed")
                            .build());
        }
    }

    /**
     * Cấp một access token mới từ một refresh token còn hợp lệ, để client gọi âm thầm khi
     * access token hiện tại hết hạn (hoặc sắp hết hạn) mà không cần đăng nhập lại. Không
     * yêu cầu Bearer token - bản thân refresh token trong body mới là thứ được xác thực.
     */
    @PostMapping("/refresh")
    public ResponseEntity<AuthResponse> refresh(@Valid @RequestBody RefreshTokenRequest request) {
        try {
            String token = authService.refreshAccessToken(request.getRefreshToken());
            return ResponseEntity.ok(AuthResponse.builder()
                    .token(token)
                    .message("Token refreshed")
                    .build());
        } catch (IllegalArgumentException e) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(AuthResponse.builder()
                            .message(e.getMessage())
                            .build());
        } catch (Exception e) {
            logger.error("Unexpected error during token refresh", e);
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body(AuthResponse.builder()
                            .message("Token refresh failed")
                            .build());
        }
    }

    /**
     * [request] có thể vắng mặt hoặc không kèm {@code refreshToken} (client cũ, hoặc đã
     * mất token cục bộ) - khi đó chỉ đơn giản không thu hồi được gì ở phía server, caller
     * vẫn luôn nhận 200 vì việc đăng xuất cục bộ (xóa token khỏi thiết bị) không phụ thuộc
     * vào bước này.
     */
    @PostMapping("/logout")
    public ResponseEntity<AuthResponse> logout(@RequestBody(required = false) LogoutRequest request) {
        if (request != null && request.getRefreshToken() != null && !request.getRefreshToken().isBlank()) {
            authService.logout(request.getRefreshToken());
        }
        return ResponseEntity.ok(AuthResponse.builder()
                .message("Logged out successfully")
                .build());
    }
}
