package com.steptrack.service;

import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;

/**
 * Thay thế {@link GeminiConsultantAiClient} ở profile {@code test} để các integration test
 * không bao giờ gọi Gemini API thật (tốn phí). Nằm trong test sources nhưng vẫn được
 * component scan {@code com.steptrack} nhận diện như mọi bean khác, vì test classpath bao
 * gồm cả hai source root.
 */
@Service
@Profile("test")
public class StubConsultantAiClient implements ConsultantAiClient {

    public static final String CANNED_ADVICE =
            "Great progress this week - keep up the consistent walking!";

    @Override
    public String getAdvice(String systemPrompt, String userPrompt) {
        return CANNED_ADVICE;
    }
}
