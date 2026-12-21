package com.steptrack.repository;

import com.steptrack.model.UserProfile;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import java.util.List;
import java.util.UUID;

@Repository
public interface UserProfileRepository extends JpaRepository<UserProfile, UUID> {

    /**
     * Tìm bạn bè: khớp các {@code fullName} khác null có chứa {@code query} (không phân
     * biệt hoa/thường), loại trừ caller, giới hạn tối đa 20 kết quả (tìm tên không giới hạn
     * sẽ cho phép bất kỳ user đã đăng nhập nào liệt kê toàn bộ user base).
     */
    List<UserProfile> findTop20ByFullNameContainingIgnoreCaseAndIdNot(String query, UUID selfId);

    /** Hàng "discover" của tab Connect - 20 profile được tạo gần đây nhất ngoài trừ caller. */
    List<UserProfile> findTop20ByIdNotOrderByCreatedAtDesc(UUID selfId);

    boolean existsByUsernameIgnoreCase(String username);

    boolean existsByUsernameIgnoreCaseAndIdNot(String username, UUID selfId);
}
