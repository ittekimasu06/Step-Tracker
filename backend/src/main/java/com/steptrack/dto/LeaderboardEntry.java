package com.steptrack.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;
import java.util.UUID;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class LeaderboardEntry {

    private UUID userId;
    private String fullName;
    private String avatarId;
    private int steps;

    // Dùng Boolean (boxed), không dùng primitive - `boolean isSelf` primitive sẽ có getter
    // `isSelf()` của Lombok, và Jackson sẽ bỏ tiền tố "is" rồi serialize thành JSON key
    // "self" chứ không phải "isSelf". Boolean (boxed) có getter `getIsSelf()`, được Jackson
    // serialize đúng thành "isSelf" - cùng quy ước đã dùng ở UserProfile.profileCompleted.
    private Boolean isSelf;
}
