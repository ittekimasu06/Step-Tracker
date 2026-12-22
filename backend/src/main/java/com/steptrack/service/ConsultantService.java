package com.steptrack.service;

import com.steptrack.model.DailySteps;
import com.steptrack.model.User;
import com.steptrack.model.UserProfile;
import com.steptrack.repository.DailyStepsRepository;
import com.steptrack.repository.UserProfileRepository;
import com.steptrack.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.authentication.AnonymousAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Tạo ra một bản tóm tắt lời khuyên sức khỏe/thể chất một lần (one-shot) dựa trên profile
 * thực tế của người dùng và lịch sử bước đi gần đây, thông qua {@link ConsultantAiClient}.
 * Cố ý không bọc trong một {@code @Transactional} duy nhất - mỗi lượt đọc DB bên dưới là
 * một transaction ngắn, độc lập (không có association lazy nào cần giữ mở), để không giữ
 * một connection trong pool suốt toàn bộ thời gian gọi Gemini bên ngoài.
 */
@Service
@RequiredArgsConstructor
public class ConsultantService {

    private static final Logger logger = LoggerFactory.getLogger(ConsultantService.class);
    private static final int HISTORY_DAYS = 14;
    private static final long COOLDOWN_SECONDS = 30;

    // Nhu cầu nước cơ bản theo cân nặng (30-35ml/kg là khoảng khuyến nghị hydrat hóa phổ
    // biến, lấy giá trị giữa) cộng thêm lượng nước bù đắp cho vận động (ACSM khuyến nghị
    // bù 400-800ml cho mỗi giờ tập luyện để bù lượng mồ hôi mất đi, lấy giá trị giữa).
    private static final double ML_PER_KG = 33.0;
    private static final double ML_PER_ACTIVE_HOUR = 500.0;
    private static final double DEFAULT_WEIGHT_KG = 65.0;

    // Mốc 150 phút/tuần của Tổ chức Y tế Thế giới - cùng mốc đã dùng ở mục 1.1 của báo
    // cáo - quy đổi ra trung bình mỗi ngày để so sánh với dữ liệu thực tế gần đây.
    private static final double WHO_ACTIVE_MINUTES_PER_DAY = 150.0 / 7.0;
    private static final int INTENSITY_WINDOW_DAYS = 7;

    private static final String SYSTEM_PROMPT = """
            You are a supportive fitness and wellness companion inside a step-tracking app. \
            You give general encouragement and lifestyle suggestions based only on the \
            activity data provided below - you are not a doctor, you do not diagnose \
            conditions, and you do not prescribe treatment. If something in the data \
            suggests a real health concern, suggest the user talk to a real doctor rather \
            than offering a medical opinion yourself. Avoid specific numeric prescriptions \
            (exact calorie targets, target heart-rate zones, water intake, sleep hours, or \
            an exercise-intensity rating) - the app computes and appends those separately \
            from real activity data, so repeating or guessing them yourself would create \
            duplicate or conflicting numbers. Profile fields marked "not provided" are \
            genuinely unknown - do not guess or assume a value for them. This is a single, \
            standalone request with no memory of past conversations - do not refer to \
            "last time" or imply you remember the user from before. Keep the response to \
            one or two short paragraphs, warm and encouraging in tone.""";

    private final UserRepository userRepository;
    private final UserProfileRepository userProfileRepository;
    private final DailyStepsRepository dailyStepsRepository;
    private final ConsultantAiClient consultantAiClient;

    private final Map<UUID, Instant> lastRequestAt = new ConcurrentHashMap<>();

    public String getAdvice(String email) {
        if (email == null || email.isEmpty()) {
            throw new IllegalArgumentException("Email cannot be empty");
        }

        User user = userRepository.findByEmail(email)
                .orElseThrow(() -> new IllegalArgumentException("User not found"));

        Instant last = lastRequestAt.get(user.getId());
        if (last != null && last.plusSeconds(COOLDOWN_SECONDS).isAfter(Instant.now())) {
            throw new IllegalArgumentException("Please wait a moment before requesting advice again");
        }

        UserProfile profile = userProfileRepository.findById(user.getId())
                .orElseGet(() -> UserProfile.builder()
                        .id(user.getId())
                        .profileCompleted(false)
                        .build());

        List<DailySteps> history = dailyStepsRepository
                .findByUserIdAndStepDateGreaterThanEqualOrderByStepDateAsc(
                        user.getId(), LocalDate.now().minusDays(HISTORY_DAYS - 1L));

        String userPrompt = buildDataSummary(profile, history);
        String generalAdvice = consultantAiClient.getAdvice(SYSTEM_PROMPT, userPrompt);
        String advice = appendComputedMetrics(generalAdvice, profile, history);

        lastRequestAt.put(user.getId(), Instant.now());
        logger.info("Consultant advice generated for user: {}", email);
        return advice;
    }

    /**
     * Nối đoạn lời khuyên tổng quát do AI sinh ra với 3 chỉ số cố định, tính toán thật từ
     * dữ liệu thay vì để mô hình ngôn ngữ tự đoán - đúng cấu trúc hiển thị mà giao diện
     * mong đợi (xem {@code ConsultantScreen}): một đoạn văn tổng quát, theo sau là ba dòng
     * "Nhãn: giá trị [emoji]" cố định.
     */
    private String appendComputedMetrics(String generalAdvice, UserProfile profile, List<DailySteps> history) {
        int todayActiveMinutes = history.isEmpty() ? 0 : history.get(history.size() - 1).getActiveMinutes();
        double waterLiters = recommendedWaterLiters(profile, todayActiveMinutes);
        String restHours = formatHours(recommendedRestHours(profile, todayActiveMinutes));
        String intensity = exerciseIntensityRating(history);

        return "%s\n\nWater intake: %.1f L 💧\nRest time: %s hours ⌚\nExercise intensity: %s"
                .formatted(generalAdvice.strip(), waterLiters, restHours, intensity);
    }

    /**
     * Lượng nước khuyến nghị uống trong ngày (lít) = nhu cầu cơ bản theo cân nặng +
     * lượng bù đắp cho số phút hoạt động hôm nay. Dùng cân nặng mặc định khi hồ sơ chưa
     * cung cấp - cùng cách các công thức khác trong app xử lý dữ liệu thiếu (mục 2.9.3).
     */
    private double recommendedWaterLiters(UserProfile profile, int todayActiveMinutes) {
        double weightKg = profile.getWeightKg() != null ? profile.getWeightKg().doubleValue() : DEFAULT_WEIGHT_KG;
        double baseMl = weightKg * ML_PER_KG;
        double activityMl = (todayActiveMinutes / 60.0) * ML_PER_ACTIVE_HOUR;
        return (baseMl + activityMl) / 1000.0;
    }

    /**
     * Thời gian nghỉ ngơi khuyến nghị (giờ), dựa trên khuyến nghị theo độ tuổi của
     * National Sleep Foundation (7-9 giờ cho người trưởng thành, giảm nhẹ với người từ 65
     * tuổi), cộng thêm nửa giờ nếu hôm nay đã đạt mục tiêu phút hoạt động - nhu cầu phục
     * hồi tăng theo cường độ vận động.
     */
    private double recommendedRestHours(UserProfile profile, int todayActiveMinutes) {
        Integer age = profile.getAge();
        double base = (age != null && age >= 65) ? 7.5 : 8.0;
        Integer activeGoal = profile.getActiveMinutesGoal();
        if (activeGoal != null && activeGoal > 0 && todayActiveMinutes >= activeGoal) {
            base += 0.5;
        }
        return base;
    }

    /**
     * Đánh giá cường độ vận động trong {@link #INTENSITY_WINDOW_DAYS} ngày gần nhất, dựa
     * trên trung bình số phút hoạt động/ngày so với mốc khuyến nghị của WHO - không dùng
     * dữ liệu một ngày đơn lẻ vì dễ bị nhiễu bởi những ngày bất thường.
     */
    private String exerciseIntensityRating(List<DailySteps> history) {
        if (history.isEmpty()) {
            return "Not enough data 😐";
        }
        List<DailySteps> recent = history.size() <= INTENSITY_WINDOW_DAYS
                ? history
                : history.subList(history.size() - INTENSITY_WINDOW_DAYS, history.size());
        double avgActiveMinutes = recent.stream().mapToInt(DailySteps::getActiveMinutes).average().orElse(0);

        if (avgActiveMinutes >= WHO_ACTIVE_MINUTES_PER_DAY) {
            return "Good 😊";
        }
        if (avgActiveMinutes >= WHO_ACTIVE_MINUTES_PER_DAY / 2) {
            return "Moderate 😐";
        }
        return "Needs improvement 💪";
    }

    /** "8" thay vì "8.0" cho số giờ tròn, "7.5" khi có phần lẻ - số giờ nghỉ nói theo
     * cách tự nhiên hơn so với luôn hiển thị một chữ số thập phân cố định. */
    private String formatHours(double hours) {
        return hours == Math.floor(hours) ? String.valueOf((long) hours) : String.format("%.1f", hours);
    }

    private String buildDataSummary(UserProfile profile, List<DailySteps> history) {
        StringBuilder sb = new StringBuilder();
        sb.append("User profile:\n");
        sb.append("- Age: ").append(orNotProvided(profile.getAge())).append('\n');
        sb.append("- Weight (kg): ").append(orNotProvided(profile.getWeightKg())).append('\n');
        sb.append("- Height (cm): ").append(orNotProvided(profile.getHeightCm())).append('\n');
        sb.append("- Gender: ").append(orNotProvided(profile.getGender())).append('\n');
        sb.append("- Daily step goal: ").append(orNotProvided(profile.getStepGoal())).append('\n');
        sb.append("- Daily active-minutes goal: ").append(orNotProvided(profile.getActiveMinutesGoal())).append('\n');
        sb.append("- Daily calorie goal: ").append(orNotProvided(profile.getCalorieGoal())).append("\n\n");

        sb.append("Step/activity history for the last ").append(HISTORY_DAYS).append(" days:\n");
        if (history.isEmpty()) {
            sb.append("No step data has been recorded yet.\n");
        } else {
            DateTimeFormatter fmt = DateTimeFormatter.ISO_LOCAL_DATE;
            for (DailySteps day : history) {
                sb.append("- ").append(day.getStepDate().format(fmt))
                        .append(": ").append(day.getStepCount()).append(" steps, ")
                        .append(day.getActiveMinutes()).append(" active minutes\n");
            }
        }

        sb.append("\nBased on this data, give the user some brief, encouraging fitness and wellness advice.");
        return sb.toString();
    }

    private String orNotProvided(Object value) {
        return value == null ? "not provided" : value.toString();
    }

    /**
     * @return email của user đang đăng nhập, hoặc null nếu không ai đăng nhập. Xác thực ẩn
     *         danh (anonymous) được tính là chưa đăng nhập - {@code isAuthenticated()} vẫn
     *         trả về true đối với một {@link AnonymousAuthenticationToken}, có tên là
     *         "anonymousUser".
     */
    public String getCurrentUserEmail() {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null
                || !authentication.isAuthenticated()
                || authentication instanceof AnonymousAuthenticationToken) {
            return null;
        }
        return authentication.getName();
    }
}
