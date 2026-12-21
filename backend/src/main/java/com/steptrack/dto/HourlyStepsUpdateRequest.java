package com.steptrack.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * {@code @Valid} trên {@link #hours} mới là thứ khiến validation ở cấp field của từng phần
 * tử trong list thực sự chạy - một request-body parameter kiểu {@code List<T>} trần không
 * tự lan {@code @Valid} xuống các phần tử của nó.
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class HourlyStepsUpdateRequest {

    @NotEmpty(message = "At least one hour is required")
    @Valid
    private List<HourlyStepEntryRequest> hours;
}
