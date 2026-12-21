package com.steptrack.controller;

import com.steptrack.dto.ConsultantAdviceResponse;
import com.steptrack.service.ConsultantService;
import lombok.RequiredArgsConstructor;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/consultant")
@RequiredArgsConstructor
public class ConsultantController {

    private static final Logger logger = LoggerFactory.getLogger(ConsultantController.class);

    private final ConsultantService consultantService;

    /**
     * Kiểu trả về cố ý là {@code ResponseEntity<?>}, không phải kiểu thông thường
     * {@code ResponseEntity<ConsultantAdviceResponse>} - khác với các response lỗi
     * {@code .build()} trống của những controller khác, lỗi 400 ở đây mang theo một
     * {@code message} thực sự (nội dung cooldown) để client hiển thị nguyên văn thay vì
     * một thông báo lỗi chung chung. {@code ApiClient} của app Flutter đã đọc sẵn trường
     * {@code message} từ body lỗi khi có; đây là endpoint backend đầu tiên thực sự gửi nó.
     */
    @PostMapping("/advice")
    @PreAuthorize("hasRole('USER')")
    public ResponseEntity<?> getAdvice() {
        try {
            String email = consultantService.getCurrentUserEmail();
            if (email == null) {
                logger.warn("No authenticated user found");
                return ResponseEntity.status(HttpStatus.UNAUTHORIZED).build();
            }

            String advice = consultantService.getAdvice(email);
            logger.info("Consultant advice requested by user: {}", email);
            return ResponseEntity.ok(ConsultantAdviceResponse.builder().advice(advice).build());
        } catch (IllegalArgumentException e) {
            logger.warn("Invalid consultant advice request: {}", e.getMessage());
            return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(Map.of("message", e.getMessage()));
        } catch (Exception e) {
            logger.error("Error generating consultant advice", e);
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR).build();
        }
    }
}
