package com.steptrack.repository;

import com.steptrack.model.Friendship;
import com.steptrack.model.Friendship.FriendshipStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface FriendshipRepository extends JpaRepository<Friendship, UUID> {

    Optional<Friendship> findByRequesterIdAndAddresseeId(UUID requesterId, UUID addresseeId);

    /**
     * Được giới hạn phạm vi để addressee không thể bị giả mạo - chỉ tìm thấy một request
     * PENDING thực sự thuộc về {@code addresseeId}. Dùng cho accept/decline để "không tìm
     * thấy" và "không phải của bạn" không thể phân biệt được với caller (cả hai đều trả
     * về empty).
     */
    Optional<Friendship> findByIdAndAddresseeIdAndStatus(UUID id, UUID addresseeId, FriendshipStatus status);

    List<Friendship> findByAddresseeIdAndStatus(UUID addresseeId, FriendshipStatus status);

    List<Friendship> findByRequesterIdAndStatus(UUID requesterId, FriendshipStatus status);

    /**
     * Được giới hạn phạm vi để requester không thể bị giả mạo - chỉ tìm thấy một request
     * PENDING thực sự được gửi bởi {@code requesterId}. Dùng để hủy một request đã gửi,
     * cùng cơ chế "không tìm thấy" / "không phải của bạn" không phân biệt được như
     * {@link #findByIdAndAddresseeIdAndStatus}.
     */
    Optional<Friendship> findByIdAndRequesterIdAndStatus(UUID id, UUID requesterId, FriendshipStatus status);

    /**
     * Mọi friendship có {@code status} liên quan đến {@code selfId}, ở bất kỳ phía nào -
     * nguồn duy nhất cho câu hỏi "ai là bạn của tôi" mà phần còn lại của app được phép dựa
     * vào để suy ra UUID của user khác.
     */
    @Query("SELECT f FROM Friendship f WHERE f.status = :status "
            + "AND (f.requesterId = :selfId OR f.addresseeId = :selfId)")
    List<Friendship> findByStatusInvolving(@Param("selfId") UUID selfId, @Param("status") FriendshipStatus status);

    @Modifying
    @Query("DELETE FROM Friendship f WHERE f.status = :status "
            + "AND ((f.requesterId = :selfId AND f.addresseeId = :otherId) "
            + "OR (f.requesterId = :otherId AND f.addresseeId = :selfId))")
    int deleteByStatusBetween(
            @Param("selfId") UUID selfId,
            @Param("otherId") UUID otherId,
            @Param("status") FriendshipStatus status);

    boolean existsByRequesterIdAndAddresseeIdAndStatus(UUID requesterId, UUID addresseeId, FriendshipStatus status);
}
