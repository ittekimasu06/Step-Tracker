package com.steptrack.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Profile;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;

/**
 * Triển khai thực tế dựa trên Gemini cho {@link ConsultantAiClient}, thay thế cho triển
 * khai Anthropic Claude trước đây. Model dùng alias {@code gemini-flash-lite-latest} -
 * cùng lý do cân nhắc chi phí như lựa chọn Claude Haiku 4.5 trước đó (đây là một bản tóm
 * tắt lời khuyên one-shot, rủi ro thấp, không phải tác vụ cần đến model frontier). Cố ý
 * dùng alias thay vì ghim tên model theo ngày cụ thể - đã xác nhận thực tế rằng
 * {@code gemini-2.5-flash} (lựa chọn đầu tiên của file này) đã bị deprecate với API key
 * mới vào thời điểm triển khai, trả về lỗi 404 yêu cầu migrate; Google luôn giữ các alias
 * {@code -latest} trỏ đến một model đang được hỗ trợ, nên cách này tránh được việc phải
 * tự tay cập nhật tên model mỗi khi model đã ghim bị gỡ bỏ.
 *
 * <p>Gọi trực tiếp Gemini REST API thuần (không phụ thuộc Google Gen AI SDK) qua
 * {@code RestClient} của Spring, vốn đã có sẵn thông qua {@code spring-boot-starter-web} -
 * thêm một dependency HTTP client khác là không đáng cho một lệnh POST JSON đơn giản.
 *
 * <p>Bị loại khỏi profile {@code test} - {@code StubConsultantAiClient} (trong test
 * sources) đảm nhiệm thay ở đó, nên {@code mvn verify} không bao giờ gọi Gemini API thật
 * và tốn phí.
 */
@Service
@Profile("!test")
public class GeminiConsultantAiClient implements ConsultantAiClient {

    private static final String MODEL = "gemini-flash-lite-latest";
    private static final String ENDPOINT =
            "https://generativelanguage.googleapis.com/v1beta/models/" + MODEL + ":generateContent";

    private final RestClient restClient = RestClient.create();
    private final ObjectMapper mapper = new ObjectMapper();
    private final String apiKey;

    public GeminiConsultantAiClient(@Value("${gemini.api-key}") String apiKey) {
        this.apiKey = apiKey;
    }

    @Override
    public String getAdvice(String systemPrompt, String userPrompt) {
        if (apiKey == null || apiKey.isBlank()) {
            throw new IllegalStateException("GEMINI_API_KEY is not configured");
        }

        ObjectNode body = mapper.createObjectNode();
        body.putObject("systemInstruction")
                .putArray("parts")
                .addObject()
                .put("text", systemPrompt);

        ArrayNode contents = body.putArray("contents");
        contents.addObject()
                .putArray("parts")
                .addObject()
                .put("text", userPrompt);

        JsonNode response = restClient.post()
                .uri(ENDPOINT + "?key={key}", apiKey)
                .contentType(MediaType.APPLICATION_JSON)
                .body(body)
                .retrieve()
                .body(JsonNode.class);

        StringBuilder advice = new StringBuilder();
        if (response != null) {
            for (JsonNode part : response.path("candidates").path(0).path("content").path("parts")) {
                advice.append(part.path("text").asText(""));
            }
        }
        return advice.toString();
    }
}
