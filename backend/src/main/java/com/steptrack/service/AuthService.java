package com.steptrack.service;

import com.steptrack.dto.AuthTokens;
import com.steptrack.dto.LoginRequest;
import com.steptrack.dto.RegisterRequest;
import com.steptrack.model.RefreshToken;
import com.steptrack.model.User;
import com.steptrack.model.UserProfile;
import com.steptrack.repository.RefreshTokenRepository;
import com.steptrack.repository.UserProfileRepository;
import com.steptrack.repository.UserRepository;
import com.steptrack.security.JwtProvider;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Lazy;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDateTime;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;

@Service
public class AuthService {

    private static final Logger logger = LoggerFactory.getLogger(AuthService.class);
    private static final SecureRandom RANDOM = new SecureRandom();
    private static final long VERIFICATION_CODE_TTL_MINUTES = 15;
    private static final long RESEND_COOLDOWN_SECONDS = 60;
    private static final int MAX_FAILED_LOGIN_ATTEMPTS = 5;
    private static final long LOGIN_LOCKOUT_MINUTES = 15;

    private final UserRepository userRepository;
    private final UserProfileRepository userProfileRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtProvider jwtProvider;
    private final EmailService emailService;
    private final RefreshTokenRepository refreshTokenRepository;

    /** Thời hạn sống của refresh token, tính bằng mili-giây - dài hơn nhiều so với access
     * token ({@code jwt.expiration}) vì chính refresh token mới là thứ cho phép thu hồi
     * (xem {@link #logout}/{@link #resetPassword}), nên không cần ngắn hạn như access
     * token để giới hạn rủi ro bị đánh cắp. */
    @Value("${jwt.refresh.expiration}")
    private long refreshTokenExpirationMs;

    // Cùng dạng cooldown-map như ConsultantService - khóa theo email (không phải UUID; một
    // yêu cầu resend có thể đến với một email mà User đã tồn tại nhưng chưa được xác minh,
    // đây là trạng thái duy nhất mà cơ chế throttle này cần bao quát).
    private final Map<String, Instant> lastResendAt = new ConcurrentHashMap<>();

    // Tách riêng khỏi lastResendAt - cooldown của map đó được khóa theo email đang ở giữa
    // quá trình register và verify-email, hoặc đang đổi email; một yêu cầu password-reset
    // có thể xảy ra trên một tài khoản đã xác minh đầy đủ, đang ở trạng thái rảnh, đây là
    // trường hợp đủ khác biệt để không nên dùng chung throttle (tách riêng cũng tránh việc
    // cooldown của flow này chặn flow kia trên cùng một địa chỉ email).
    private final Map<String, Instant> lastPasswordResetSentAt = new ConcurrentHashMap<>();

    /** Số lần đăng nhập sai liên tiếp và thời điểm hết khóa (nếu có), khóa theo email -
     * cùng kiểu cooldown-map như hai map ở trên. Không phân biệt "sai mật khẩu" hay "không
     * tìm thấy tài khoản" khi đếm (cả hai đều tăng bộ đếm như nhau) - cùng lý do {@link
     * #login} trả về một thông báo lỗi chung cho cả hai trường hợp: nếu chỉ khóa một trong
     * hai, một kẻ tấn công có thể dò được email nào đã đăng ký dựa vào việc tài khoản đó
     * có bị khóa sau nhiều lần thử hay không. */
    private final Map<String, FailedLoginState> failedLoginAttempts = new ConcurrentHashMap<>();

    private record FailedLoginState(int count, LocalDateTime lockedUntil) {}

    // Tự inject chính nó (lazy, để tránh lỗi circular-eager-init) để
    // @Transactional(REQUIRES_NEW) của createUserInNewTransaction thực sự đi
    // qua Spring proxy - gọi trực tiếp `this.createUserInNewTransaction(...)`
    // sẽ bỏ qua proxy hoàn toàn (một hạn chế đã biết của Spring AOP) và âm thầm
    // chạy trong transaction hiện tại của caller thay vì tạo transaction mới.
    // Viết tay (không dùng @RequiredArgsConstructor) vì Lombok không đảm bảo sẽ
    // sao chép @Lazy sang tham số constructor được sinh ra.
    private final AuthService self;

    public AuthService(
            UserRepository userRepository,
            UserProfileRepository userProfileRepository,
            PasswordEncoder passwordEncoder,
            JwtProvider jwtProvider,
            EmailService emailService,
            RefreshTokenRepository refreshTokenRepository,
            @Lazy AuthService self) {
        this.userRepository = userRepository;
        this.userProfileRepository = userProfileRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtProvider = jwtProvider;
        this.emailService = emailService;
        this.refreshTokenRepository = refreshTokenRepository;
        this.self = self;
    }

    /**
     * Khác với trước khi có email verification, hàm này không còn trả về một session dùng
     * được ngay - tài khoản chưa thể đăng nhập cho đến khi {@link #verifyEmail} thành công.
     * Caller (AuthController) trả về {@code requiresVerification: true} và không kèm token.
     */
    @Transactional
    public void register(RegisterRequest request) {
        if (!request.getPassword().equals(request.getPasswordConfirm())) {
            logger.warn("Registration failed: passwords do not match for {}", request.getEmail());
            throw new IllegalArgumentException("Passwords do not match");
        }

        if (userRepository.existsByEmail(request.getEmail())) {
            logger.warn("Registration failed: email already exists {}", request.getEmail());
            throw new IllegalArgumentException("Email already registered");
        }

        if (userProfileRepository.existsByUsernameIgnoreCase(request.getUsername())) {
            logger.warn("Registration failed: username already exists {}", request.getUsername());
            throw new IllegalArgumentException("Username already taken");
        }

        // Được tạo và commit trong một transaction riêng, đã đóng (xem
        // createUserInNewTransaction) trước cả khi câu lệnh insert user_profiles bên dưới
        // bắt đầu - đã thử flush() trong cùng transaction trước và KHÔNG giải quyết được vấn
        // đề này (đã kiểm chứng bằng test thực tế): Hibernate không có quan hệ JPA nào được
        // map giữa User và UserProfile (chúng chỉ dùng chung giá trị id, FK chỉ tồn tại ở DDL
        // thô, không được Hibernate nhận diện qua cơ chế order_inserts dependency detection),
        // nên việc batching theo từng loại entity vẫn có thể flush insert user_profiles trước
        // insert users trong cùng một lần flush/commit, vi phạm FK. Một transaction thực sự
        // tách riêng và được commit độc lập sẽ tránh được vấn đề này bất kể hành vi
        // batching/thứ tự ra sao.
        User user = self.createUserInNewTransaction(request);

        // Khác với mọi field khác của profile (được điền sau trong bước profile-setup),
        // username phải được lưu ngay lúc đăng ký, nên một UserProfile khởi tạo được tạo ở
        // đây thay vì dựa vào cơ chế lazy-create dự phòng của ProfileService - cơ chế dự
        // phòng đó vẫn tồn tại và vẫn kích hoạt cho các tài khoản được tạo trước khi có field
        // này, và cho đăng nhập Google (xem loginWithGoogle).
        UserProfile profile = UserProfile.builder()
                .id(user.getId())
                .username(request.getUsername())
                .profileCompleted(false)
                .createdAt(LocalDateTime.now())
                .updatedAt(LocalDateTime.now())
                .build();
        userProfileRepository.save(profile);

        issueAndSendVerificationCode(user, user.getEmail());

        logger.info("New user registered: {}", request.getEmail());
    }

    /**
     * Sinh một mã mới, lưu lại kèm thời hạn mới, và gửi email đến [targetEmail] - không phải
     * lúc nào cũng là {@code user.getEmail()}: xác nhận đổi email (xem {@link
     * #requestEmailChange}) sẽ gửi đến địa chỉ mới đang chờ xác nhận, trong khi mã vẫn được
     * lưu trên cùng một bản ghi.
     */
    private void issueAndSendVerificationCode(User user, String targetEmail) {
        String code = String.format("%06d", RANDOM.nextInt(1_000_000));
        user.setVerificationCode(code);
        user.setVerificationCodeExpiresAt(LocalDateTime.now().plusMinutes(VERIFICATION_CODE_TTL_MINUTES));
        userRepository.save(user);
        emailService.sendVerificationCode(targetEmail, code);
    }

    /** Ném lỗi nếu mã đã lưu của [user] không khớp [code] hoặc đã hết hạn. */
    private void validateVerificationCode(User user, String code) {
        if (user.getVerificationCode() == null || !user.getVerificationCode().equals(code)) {
            throw new IllegalArgumentException("Incorrect verification code");
        }
        if (user.getVerificationCodeExpiresAt() == null
                || user.getVerificationCodeExpiresAt().isBefore(LocalDateTime.now())) {
            throw new IllegalArgumentException("Verification code has expired - request a new one");
        }
    }

    /**
     * Chạy trong một transaction riêng, được commit độc lập. Phải được gọi qua
     * {@code self.createUserInNewTransaction(...)}, không bao giờ qua {@code this.},
     * nếu không propagation {@code REQUIRES_NEW} sẽ âm thầm không có tác dụng (tự gọi
     * chính mình bỏ qua Spring proxy vốn là nơi hiện thực propagation này).
     */
    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public User createUserInNewTransaction(RegisterRequest request) {
        User user = User.builder()
                .id(UUID.randomUUID())
                .email(request.getEmail())
                .passwordHash(passwordEncoder.encode(request.getPassword()))
                // Ghi đè giá trị mặc định fail-open của entity (xem Javadoc của
                // User.emailVerified) - đây là nhánh duy nhất thực sự cần trạng thái
                // false-cho-đến-khi-được-xác-minh.
                .emailVerified(false)
                .createdAt(LocalDateTime.now())
                .updatedAt(LocalDateTime.now())
                .build();
        return userRepository.save(user);
    }

    /**
     * Cấp một cặp access token (JWT ngắn hạn, dùng cho mọi request thường ngày) + refresh
     * token (dài hạn, lưu một bản ghi {@link RefreshToken} ở server để có thể thu hồi) -
     * gọi ở mọi luồng xác thực thành công (đăng nhập, xác thực email, đặt lại mật khẩu,
     * đổi email, đăng nhập Google), thay cho việc chỉ cấp một JWT sống 30 ngày như trước
     * đây. Access token ngắn hạn giới hạn đúng khoảng thời gian một token bị đánh cắp còn
     * dùng được; refresh token dài hạn nhưng thu hồi được bù lại để người dùng không phải
     * đăng nhập lại liên tục.
     */
    private AuthTokens issueTokens(User user) {
        String accessToken = jwtProvider.generateToken(user.getEmail());
        String refreshToken = issueRefreshToken(user.getId());
        return new AuthTokens(accessToken, refreshToken);
    }

    /** Sinh một refresh token mới (chuỗi ngẫu nhiên, không phải JWT - không cần tự ký vì
     * tính hợp lệ được xác nhận bằng cách tra cứu trong {@link RefreshTokenRepository},
     * không phải bằng chữ ký), lưu lại SHA-256 của nó, và trả về giá trị thô để gửi cho
     * client. */
    private String issueRefreshToken(UUID userId) {
        String rawToken = UUID.randomUUID().toString() + UUID.randomUUID();
        RefreshToken entity = RefreshToken.builder()
                .userId(userId)
                .tokenHash(hashToken(rawToken))
                .expiresAt(LocalDateTime.now().plus(Duration.ofMillis(refreshTokenExpirationMs)))
                .build();
        refreshTokenRepository.save(entity);
        return rawToken;
    }

    private static String hashToken(String rawToken) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hash = digest.digest(rawToken.getBytes(StandardCharsets.UTF_8));
            StringBuilder hex = new StringBuilder(hash.length * 2);
            for (byte b : hash) {
                hex.append(String.format("%02x", b));
            }
            return hex.toString();
        } catch (NoSuchAlgorithmException e) {
            // SHA-256 luôn có sẵn trên mọi JVM chuẩn - nhánh này không bao giờ thực sự chạy.
            throw new IllegalStateException("SHA-256 not available", e);
        }
    }

    /**
     * Cấp một access token mới từ một [refreshToken] còn hợp lệ, không yêu cầu đăng nhập
     * lại. Không xoay vòng (rotate) refresh token - cùng refresh token có thể dùng lại
     * nhiều lần cho đến khi hết hạn hoặc bị thu hồi qua {@link #logout}/{@link
     * #resetPassword}/xóa tài khoản, đủ đơn giản cho quy mô một ứng dụng cá nhân.
     */
    @Transactional(readOnly = true)
    public String refreshAccessToken(String refreshToken) {
        RefreshToken entity = refreshTokenRepository.findByTokenHash(hashToken(refreshToken))
                .orElseThrow(() -> new IllegalArgumentException("Invalid or expired refresh token"));
        if (entity.getExpiresAt().isBefore(LocalDateTime.now())) {
            throw new IllegalArgumentException("Invalid or expired refresh token");
        }
        User user = userRepository.findById(entity.getUserId())
                .orElseThrow(() -> new IllegalArgumentException("Invalid or expired refresh token"));
        return jwtProvider.generateToken(user.getEmail());
    }

    /** Thu hồi đúng một phiên (một refresh token cụ thể) - không ảnh hưởng tới các thiết
     * bị/phiên khác đang đăng nhập cùng tài khoản. Idempotent: gọi với một refresh token
     * không tồn tại (đã bị thu hồi từ trước, hoặc không hợp lệ) vẫn trả về bình thường,
     * vì kết quả cuối cùng - refresh token đó không còn dùng được nữa - đã đúng như mong
     * muốn trong cả hai trường hợp. */
    @Transactional
    public void logout(String refreshToken) {
        refreshTokenRepository.deleteByTokenHash(hashToken(refreshToken));
    }

    /** Mỗi ngày một lần, xóa các refresh token đã hết hạn - chỉ dọn rác định kỳ, không ảnh
     * hưởng tới phiên nào còn hiệu lực, cùng kiểu với {@link StepService#purgeOldHourlyData()}. */
    @Scheduled(cron = "0 30 3 * * *")
    @Transactional
    public void purgeExpiredRefreshTokens() {
        refreshTokenRepository.deleteByExpiresAtBefore(LocalDateTime.now());
        logger.info("Purged expired refresh tokens");
    }

    public AuthTokens login(LoginRequest request) {
        String email = request.getEmail();
        checkNotLockedOut(email);

        User user = userRepository.findByEmail(email).orElse(null);
        boolean passwordOk = user != null && passwordEncoder.matches(request.getPassword(), user.getPasswordHash());
        if (!passwordOk) {
            recordFailedLogin(email);
            logger.warn("Login failed: invalid credentials for {}", email);
            throw new BadCredentialsException("Invalid email or password");
        }

        if (!Boolean.TRUE.equals(user.getEmailVerified())) {
            // Mật khẩu đúng nhưng bị chặn vì lý do khác - không tính là một lần đăng nhập
            // sai (không tăng bộ đếm), vì đây không phải một tín hiệu dò mật khẩu.
            logger.warn("Login failed: email not verified {}", email);
            throw new EmailNotVerifiedException("Please verify your email before signing in");
        }

        failedLoginAttempts.remove(email);
        logger.info("User logged in: {}", email);
        return issueTokens(user);
    }

    /** Ném {@link LoginLockedException} nếu [email] đang trong thời gian bị khóa do đăng
     * nhập sai quá nhiều lần gần đây; tự dọn sạch trạng thái cũ nếu khóa đã hết hạn, để lần
     * đăng nhập tiếp theo được tính lại từ đầu với đủ {@link #MAX_FAILED_LOGIN_ATTEMPTS}
     * lượt thử, thay vì tiếp tục cộng dồn vô thời hạn từ lần khóa trước. */
    private void checkNotLockedOut(String email) {
        FailedLoginState state = failedLoginAttempts.get(email);
        if (state == null || state.lockedUntil() == null) {
            return;
        }
        if (state.lockedUntil().isAfter(LocalDateTime.now())) {
            long minutesLeft = Math.max(1, Duration.between(LocalDateTime.now(), state.lockedUntil()).toMinutes() + 1);
            throw new LoginLockedException(
                    "Too many failed login attempts. Try again in " + minutesLeft + " minute(s).");
        }
        failedLoginAttempts.remove(email);
    }

    private void recordFailedLogin(String email) {
        failedLoginAttempts.compute(email, (key, state) -> {
            int count = (state == null ? 0 : state.count()) + 1;
            LocalDateTime lockedUntil = count >= MAX_FAILED_LOGIN_ATTEMPTS
                    ? LocalDateTime.now().plusMinutes(LOGIN_LOCKOUT_MINUTES)
                    : null;
            return new FailedLoginState(count, lockedUntil);
        });
    }

    @Transactional
    public AuthTokens verifyEmail(String email, String code) {
        User user = userRepository.findByEmail(email)
                .orElseThrow(() -> new IllegalArgumentException("User not found"));

        if (Boolean.TRUE.equals(user.getEmailVerified())) {
            // Đã xác minh rồi (ví dụ: tab cũ/dùng lại) - hoàn tất đăng nhập lại ở đây thay vì
            // báo lỗi là vô hại và đúng với ý định thực sự của người dùng.
            return issueTokens(user);
        }
        validateVerificationCode(user, code);

        user.setEmailVerified(true);
        user.setVerificationCode(null);
        user.setVerificationCodeExpiresAt(null);
        userRepository.save(user);

        logger.info("Email verified for: {}", email);
        return issueTokens(user);
    }

    @Transactional
    public void resendVerificationCode(String email) {
        User user = userRepository.findByEmail(email)
                .orElseThrow(() -> new IllegalArgumentException("User not found"));
        if (Boolean.TRUE.equals(user.getEmailVerified())) {
            throw new IllegalArgumentException("This account is already verified");
        }

        Instant last = lastResendAt.get(email);
        if (last != null && last.plusSeconds(RESEND_COOLDOWN_SECONDS).isAfter(Instant.now())) {
            throw new IllegalArgumentException("Please wait a moment before requesting another code");
        }

        issueAndSendVerificationCode(user, user.getEmail());
        lastResendAt.put(email, Instant.now());
        logger.info("Verification code resent to: {}", email);
    }

    /**
     * Bắt đầu quá trình đổi email cho user đang đăng nhập tại [currentEmail]: xác minh
     * [currentPassword] (một session bị chiếm quyền không được phép âm thầm chiếm luôn danh
     * tính tài khoản), từ chối [newEmail] trùng với email hiện tại hoặc đã được dùng, sau đó
     * gửi OTP đến [newEmail] - việc đổi email chỉ có hiệu lực khi {@link #confirmEmailChange}
     * thành công.
     */
    @Transactional
    public void requestEmailChange(String currentEmail, String currentPassword, String newEmail) {
        User user = userRepository.findByEmail(currentEmail)
                .orElseThrow(() -> new IllegalArgumentException("User not found"));

        if (!passwordEncoder.matches(currentPassword, user.getPasswordHash())) {
            logger.warn("Email change request failed: incorrect password for {}", currentEmail);
            throw new BadCredentialsException("Incorrect password");
        }
        if (newEmail.equalsIgnoreCase(currentEmail)) {
            throw new IllegalArgumentException("New email must be different from your current one");
        }
        if (userRepository.existsByEmailIgnoreCase(newEmail)) {
            throw new IllegalArgumentException("Email already in use");
        }

        user.setPendingEmail(newEmail);
        issueAndSendVerificationCode(user, newEmail);
        logger.info("Email change requested for {}: pending {}", currentEmail, newEmail);
    }

    /**
     * Hoàn tất việc đổi email đã bắt đầu bởi {@link #requestEmailChange}: khi thành công,
     * {@code email} của [User] trở thành địa chỉ đang chờ trước đó, và - vì subject của JWT
     * chính là email (xem {@code JwtProvider}) - một cặp token mới được trả về để caller
     * thay thế token cũ, giống như {@link #verifyEmail} đã làm cho luồng đăng ký.
     */
    @Transactional
    public AuthTokens confirmEmailChange(String currentEmail, String code) {
        User user = userRepository.findByEmail(currentEmail)
                .orElseThrow(() -> new IllegalArgumentException("User not found"));

        String pendingEmail = user.getPendingEmail();
        if (pendingEmail == null) {
            throw new IllegalArgumentException("No pending email change");
        }
        validateVerificationCode(user, code);
        // Kiểm tra lại lần nữa ở đây: đóng khe hở race condition khi một tài khoản khác nhắm
        // đến cùng địa chỉ mới sau yêu cầu này nhưng lại xác nhận trước.
        if (userRepository.existsByEmailIgnoreCase(pendingEmail)) {
            throw new IllegalArgumentException("Email already in use");
        }

        user.setEmail(pendingEmail);
        user.setPendingEmail(null);
        user.setVerificationCode(null);
        user.setVerificationCodeExpiresAt(null);
        userRepository.save(user);

        try {
            emailService.sendEmailChangedNotice(currentEmail, pendingEmail);
        } catch (Exception e) {
            // Best-effort - việc đổi email đã thành công và được commit ở trên rồi, nên gửi
            // thông báo thất bại không bao giờ được phép hoàn tác việc đó.
            logger.warn("Failed to send email-changed notice to {}: {}", currentEmail, e.getMessage());
        }

        logger.info("Email changed from {} to {}", currentEmail, pendingEmail);
        return issueTokens(user);
    }

    @Transactional
    public void resendEmailChangeCode(String currentEmail) {
        User user = userRepository.findByEmail(currentEmail)
                .orElseThrow(() -> new IllegalArgumentException("User not found"));
        if (user.getPendingEmail() == null) {
            throw new IllegalArgumentException("No pending email change");
        }

        Instant last = lastResendAt.get(currentEmail);
        if (last != null && last.plusSeconds(RESEND_COOLDOWN_SECONDS).isAfter(Instant.now())) {
            throw new IllegalArgumentException("Please wait a moment before requesting another code");
        }

        issueAndSendVerificationCode(user, user.getPendingEmail());
        lastResendAt.put(currentEmail, Instant.now());
        logger.info("Email change code resent for: {}", currentEmail);
    }

    /**
     * Gửi OTP đặt lại mật khẩu đến [email] nếu (và chỉ nếu) tồn tại tài khoản cho email đó và
     * tài khoản chưa đang trong thời gian cooldown resend - dù trường hợp nào thì hàm này
     * cũng trả về lặng lẽ (không ném exception), để
     * {@link com.steptrack.controller.AuthController#forgotPassword} luôn có thể trả về cùng
     * một thông điệp chung chung, thay vì để caller dò được email nào đã đăng ký hay đang bị
     * rate-limit.
     */
    @Transactional
    public void requestPasswordReset(String email) {
        User user = userRepository.findByEmail(email).orElse(null);
        if (user == null) {
            return;
        }

        Instant last = lastPasswordResetSentAt.get(email);
        if (last != null && last.plusSeconds(RESEND_COOLDOWN_SECONDS).isAfter(Instant.now())) {
            return;
        }

        String code = String.format("%06d", RANDOM.nextInt(1_000_000));
        user.setVerificationCode(code);
        user.setVerificationCodeExpiresAt(LocalDateTime.now().plusMinutes(VERIFICATION_CODE_TTL_MINUTES));
        userRepository.save(user);
        emailService.sendPasswordResetCode(email, code);
        lastPasswordResetSentAt.put(email, Instant.now());
        logger.info("Password reset code sent to: {}", email);
    }

    /**
     * Hoàn tất việc đặt lại mật khẩu đã bắt đầu bởi {@link #requestPasswordReset}: khi thành
     * công, cấp một cặp token mới giống như {@link #verifyEmail} đã làm, để caller được
     * đăng nhập luôn với mật khẩu mới thay vì phải đăng nhập lại ngay sau khi vừa đặt mật
     * khẩu. Thu hồi mọi refresh token cũ của tài khoản trước khi cấp token mới - một kẻ đã
     * chiếm được refresh token cũ (lý do khiến người dùng phải đặt lại mật khẩu) không được
     * phép tiếp tục dùng nó sau khi mật khẩu đã đổi.
     */
    @Transactional
    public AuthTokens resetPassword(String email, String code, String newPassword, String newPasswordConfirm) {
        if (!newPassword.equals(newPasswordConfirm)) {
            throw new IllegalArgumentException("Passwords do not match");
        }

        User user = userRepository.findByEmail(email)
                .orElseThrow(() -> new IllegalArgumentException("User not found"));
        validateVerificationCode(user, code);

        user.setPasswordHash(passwordEncoder.encode(newPassword));
        user.setVerificationCode(null);
        user.setVerificationCodeExpiresAt(null);
        userRepository.save(user);
        refreshTokenRepository.deleteByUserId(user.getId());

        logger.info("Password reset for: {}", email);
        return issueTokens(user);
    }

    public AuthTokens loginWithGoogle(String email) {
        User user = userRepository.findByEmail(email)
                .orElseGet(() -> {
                    logger.info("Creating new user from Google OAuth: {}", email);
                    User newUser = User.builder()
                            .id(UUID.randomUUID())
                            .email(email)
                            .passwordHash("") // Đăng nhập qua Google không dùng mật khẩu
                            // Google đã xác minh địa chỉ này rồi - không cần bước OTP ở đây.
                            .emailVerified(true)
                            .createdAt(LocalDateTime.now())
                            .updatedAt(LocalDateTime.now())
                            .build();
                    return userRepository.save(newUser);
                });

        logger.info("Google login successful for: {}", email);
        return issueTokens(user);
    }
}
