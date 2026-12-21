package com.steptrack.dto;

import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * {@code stepCount}/{@code activeMinutes}/goals đều được đọc phía server từ dữ liệu đã lưu
 * của chính caller tại thời điểm chia sẻ (xem {@code PostService.createPost}) - không bao
 * giờ nhận từ client, cùng lập trường "không bao giờ tin một con số xuyên suốt mà client có
 * thể giả mạo" mà phần còn lại của app áp dụng. {@code calorieCount} là ngoại lệ duy nhất:
 * khác với steps/active minutes, calories không có giá trị gốc được lưu ở đâu cả - chúng
 * được suy ra qua một công thức dựa trên MET ({@code ActivityEstimator.activityCalories})
 * chỉ tồn tại ở phía Flutter, nơi đã tính và hiển thị đúng con số này trực tiếp trên
 * dashboard ngay tại thời điểm chia sẻ. Nếu port công thức đó sang backend nữa thì sẽ phải
 * giữ đồng bộ mãi mãi hai bản triển khai độc lập của cùng một công thức đã được tinh chỉnh,
 * tài liệu hóa; tin tưởng client cho đúng một con số hiển thị ít rủi ro này (không phải
 * tiền, không phải quyền truy cập) là đánh đổi hợp lý hơn.
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class PostCreateRequest {

    @NotNull(message = "Calorie count is required")
    @Min(value = 0, message = "Calorie count cannot be negative")
    private Integer calorieCount;
}
