package com.steptrack.service;

/**
 * Bọc bất kỳ LLM nào thực sự sinh ra nội dung tư vấn. Đây là interface duy nhất trong
 * codebase này - mọi dependency khác (DB, JWT) đều miễn phí và đã có thể giả lập qua cấu
 * hình H2/test, nhưng một external API tính phí theo từng lần gọi là một loại hoàn toàn
 * khác: interface này tồn tại để test suite có thể thay bằng stub thay vì tốn tiền thật
 * khi chạy {@code mvn verify}.
 */
public interface ConsultantAiClient {
    String getAdvice(String systemPrompt, String userPrompt);
}
