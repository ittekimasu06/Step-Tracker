package com.steptrack.repository;

import com.steptrack.model.Post;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import java.util.List;
import java.util.UUID;

@Repository
public interface PostRepository extends JpaRepository<Post, UUID> {

    /**
     * Query cho feed Connect - {@code userIds} luôn là id của chính caller cộng với id của
     * các bạn bè đã accepted (được suy ra theo cùng cách mà
     * {@code FriendshipService.getLeaderboard} suy ra danh sách participant), nhờ đó một
     * post chỉ hiển thị cho đúng những người nó thực sự được chia sẻ tới.
     */
    Page<Post> findByUserIdInOrderByCreatedAtDesc(List<UUID> userIds, Pageable pageable);
}
