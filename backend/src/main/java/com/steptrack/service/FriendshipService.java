package com.steptrack.service;

import com.steptrack.dto.FriendListResponse;
import com.steptrack.dto.FriendRequestListResponse;
import com.steptrack.dto.FriendRequestResponse;
import com.steptrack.dto.FriendSummaryResponse;
import com.steptrack.dto.LeaderboardEntry;
import com.steptrack.dto.LeaderboardResponse;
import com.steptrack.dto.SentFriendRequestListResponse;
import com.steptrack.dto.SentFriendRequestResponse;
import com.steptrack.dto.UserSearchListResponse;
import com.steptrack.dto.UserSearchResult;
import com.steptrack.model.DailySteps;
import com.steptrack.model.Friendship;
import com.steptrack.model.Friendship.FriendshipStatus;
import com.steptrack.model.User;
import com.steptrack.model.UserProfile;
import com.steptrack.repository.DailyStepsRepository;
import com.steptrack.repository.FriendshipRepository;
import com.steptrack.repository.UserProfileRepository;
import com.steptrack.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.authentication.AnonymousAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.Comparator;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

/**
 * Nơi đầu tiên trong codebase này mà request của một user đã xác thực đọc dữ liệu của
 * user khác. Mọi thao tác đọc/ghi liên-user đều được giới hạn phạm vi ngay trong cấu trúc
 * câu query của repository (xem {@link FriendshipRepository}), thay vì qua một guard
 * clause "is this mine" riêng biệt có thể bị quên - UUID của bạn bè chỉ bao giờ được
 * *suy ra* từ một bản ghi {@link Friendship} đã ACCEPTED có nhắc đến caller, không bao giờ
 * được nhận trực tiếp như một tham số request chưa kiểm tra.
 */
@Service
@RequiredArgsConstructor
public class FriendshipService {

    private static final Logger logger = LoggerFactory.getLogger(FriendshipService.class);
    private static final int MIN_QUERY_LENGTH = 3;

    private final UserRepository userRepository;
    private final UserProfileRepository userProfileRepository;
    private final DailyStepsRepository dailyStepsRepository;
    private final FriendshipRepository friendshipRepository;

    public UserSearchListResponse search(String email, String query) {
        UUID selfId = requireUser(email).getId();
        if (query == null || query.trim().length() < MIN_QUERY_LENGTH) {
            throw new IllegalArgumentException(
                    "Search query must be at least " + MIN_QUERY_LENGTH + " characters");
        }

        List<UserProfile> matches =
                userProfileRepository.findTop20ByFullNameContainingIgnoreCaseAndIdNot(query.trim(), selfId);

        List<UserSearchResult> results = matches.stream()
                .map(profile -> toSearchResult(selfId, profile))
                .collect(Collectors.toList());
        return UserSearchListResponse.builder().results(results).build();
    }

    /**
     * Hàng "Connect with other people" của tab Connect - một danh sách duyệt đơn giản,
     * không cần query, để có gì đó khám phá được mà không cần biết trước tên để tìm. Sắp
     * xếp theo profile mới tạo gần đây nhất; ở quy mô hiện tại của app chưa có tín hiệu độ
     * phổ biến/hoạt động nào để dùng, cùng lý do với việc search bị giới hạn bởi
     * {@code MIN_QUERY_LENGTH} ở trên về việc tại sao danh sách này bị giới hạn số lượng
     * thay vì trả về toàn bộ user.
     */
    public UserSearchListResponse discover(String email) {
        UUID selfId = requireUser(email).getId();
        List<UserProfile> candidates = userProfileRepository.findTop20ByIdNotOrderByCreatedAtDesc(selfId);
        List<UserSearchResult> results = candidates.stream()
                .map(profile -> toSearchResult(selfId, profile))
                .collect(Collectors.toList());
        return UserSearchListResponse.builder().results(results).build();
    }

    private UserSearchResult toSearchResult(UUID selfId, UserProfile profile) {
        return UserSearchResult.builder()
                .userId(profile.getId())
                .fullName(profile.getFullName())
                .username(profile.getUsername())
                .avatarId(profile.getAvatarId())
                .status(relationshipStatus(selfId, profile.getId()))
                .build();
    }

    private String relationshipStatus(UUID selfId, UUID otherId) {
        Optional<Friendship> outgoing = friendshipRepository.findByRequesterIdAndAddresseeId(selfId, otherId);
        if (outgoing.isPresent()) {
            return outgoing.get().getStatus() == FriendshipStatus.ACCEPTED ? "FRIENDS" : "PENDING_SENT";
        }
        Optional<Friendship> incoming = friendshipRepository.findByRequesterIdAndAddresseeId(otherId, selfId);
        if (incoming.isPresent()) {
            return incoming.get().getStatus() == FriendshipStatus.ACCEPTED ? "FRIENDS" : "PENDING_RECEIVED";
        }
        return "NONE";
    }

    @Transactional
    public void sendRequest(String email, UUID targetUserId) {
        UUID selfId = requireUser(email).getId();
        if (selfId.equals(targetUserId)) {
            throw new IllegalArgumentException("Cannot send a friend request to yourself");
        }
        if (!userRepository.existsById(targetUserId)) {
            throw new IllegalArgumentException("User not found");
        }

        Optional<Friendship> reverse = friendshipRepository.findByRequesterIdAndAddresseeId(targetUserId, selfId);
        if (reverse.isPresent()) {
            Friendship existing = reverse.get();
            if (existing.getStatus() == FriendshipStatus.ACCEPTED) {
                throw new IllegalArgumentException("Already friends");
            }
            // Người kia đã gửi lời mời cho chúng ta trước rồi - lời mời hai chiều này trở
            // thành kết bạn ngay lập tức thay vì tồn tại như hai bản ghi PENDING riêng biệt.
            existing.setStatus(FriendshipStatus.ACCEPTED);
            friendshipRepository.save(existing);
            logger.info("Mutual friend request auto-accepted between {} and {}", selfId, targetUserId);
            return;
        }

        Optional<Friendship> forward = friendshipRepository.findByRequesterIdAndAddresseeId(selfId, targetUserId);
        if (forward.isPresent()) {
            throw new IllegalArgumentException(
                    forward.get().getStatus() == FriendshipStatus.ACCEPTED
                            ? "Already friends"
                            : "Friend request already sent");
        }

        friendshipRepository.save(Friendship.builder()
                .requesterId(selfId)
                .addresseeId(targetUserId)
                .status(FriendshipStatus.PENDING)
                .build());
        logger.info("Friend request sent from {} to {}", selfId, targetUserId);
    }

    public FriendRequestListResponse getIncomingRequests(String email) {
        UUID selfId = requireUser(email).getId();
        List<Friendship> incoming = friendshipRepository.findByAddresseeIdAndStatus(selfId, FriendshipStatus.PENDING);

        List<FriendRequestResponse> requests = incoming.stream()
                .map(f -> FriendRequestResponse.builder()
                        .id(f.getId())
                        .fromUserId(f.getRequesterId())
                        .fromFullName(fullNameOf(f.getRequesterId()))
                        .createdAt(f.getCreatedAt())
                        .build())
                .collect(Collectors.toList());
        return FriendRequestListResponse.builder().requests(requests).build();
    }

    public SentFriendRequestListResponse getSentRequests(String email) {
        UUID selfId = requireUser(email).getId();
        List<Friendship> outgoing = friendshipRepository.findByRequesterIdAndStatus(selfId, FriendshipStatus.PENDING);

        List<SentFriendRequestResponse> requests = outgoing.stream()
                .map(f -> SentFriendRequestResponse.builder()
                        .id(f.getId())
                        .toUserId(f.getAddresseeId())
                        .toFullName(fullNameOf(f.getAddresseeId()))
                        .createdAt(f.getCreatedAt())
                        .build())
                .collect(Collectors.toList());
        return SentFriendRequestListResponse.builder().requests(requests).build();
    }

    @Transactional
    public void cancelSentRequest(String email, UUID requestId) {
        UUID selfId = requireUser(email).getId();
        Friendship request = friendshipRepository
                .findByIdAndRequesterIdAndStatus(requestId, selfId, FriendshipStatus.PENDING)
                .orElseThrow(() -> new IllegalArgumentException("Friend request not found"));
        friendshipRepository.delete(request);
        logger.info("Friend request {} cancelled by {}", requestId, selfId);
    }

    private static final Set<String> VALID_LEADERBOARD_PERIODS = Set.of("day", "week", "month");

    public LeaderboardResponse getLeaderboard(String email, String period) {
        User self = requireUser(email);
        if (period == null || !VALID_LEADERBOARD_PERIODS.contains(period)) {
            throw new IllegalArgumentException("Invalid period - must be one of day, week, month");
        }

        LocalDate today = LocalDate.now();
        LocalDate from = switch (period) {
            case "week" -> today.minusDays(6);
            case "month" -> today.minusDays(29);
            default -> today;
        };

        List<Friendship> accepted = friendshipRepository.findByStatusInvolving(self.getId(), FriendshipStatus.ACCEPTED);
        List<UUID> participantIds = accepted.stream()
                .map(f -> f.getRequesterId().equals(self.getId()) ? f.getAddresseeId() : f.getRequesterId())
                .collect(Collectors.toList());
        participantIds.add(self.getId());

        List<LeaderboardEntry> entries = participantIds.stream()
                .map(userId -> {
                    UserProfile profile = profileOf(userId);
                    return LeaderboardEntry.builder()
                            .userId(userId)
                            .fullName(displayName(profile))
                            .avatarId(profile != null ? profile.getAvatarId() : null)
                            .steps(dailyStepsRepository.sumStepsBetween(userId, from, today))
                            .isSelf(userId.equals(self.getId()))
                            .build();
                })
                .sorted(Comparator.comparingInt(LeaderboardEntry::getSteps).reversed()
                        .thenComparing(LeaderboardEntry::getFullName))
                .collect(Collectors.toList());

        return LeaderboardResponse.builder().entries(entries).build();
    }

    @Transactional
    public void acceptRequest(String email, UUID requestId) {
        UUID selfId = requireUser(email).getId();
        Friendship request = friendshipRepository
                .findByIdAndAddresseeIdAndStatus(requestId, selfId, FriendshipStatus.PENDING)
                .orElseThrow(() -> new IllegalArgumentException("Friend request not found"));
        request.setStatus(FriendshipStatus.ACCEPTED);
        friendshipRepository.save(request);
        logger.info("Friend request {} accepted by {}", requestId, selfId);
    }

    @Transactional
    public void declineRequest(String email, UUID requestId) {
        UUID selfId = requireUser(email).getId();
        Friendship request = friendshipRepository
                .findByIdAndAddresseeIdAndStatus(requestId, selfId, FriendshipStatus.PENDING)
                .orElseThrow(() -> new IllegalArgumentException("Friend request not found"));
        friendshipRepository.delete(request);
        logger.info("Friend request {} declined by {}", requestId, selfId);
    }

    public FriendListResponse getFriends(String email) {
        UUID selfId = requireUser(email).getId();
        List<Friendship> accepted = friendshipRepository.findByStatusInvolving(selfId, FriendshipStatus.ACCEPTED);
        LocalDate today = LocalDate.now();

        List<FriendSummaryResponse> friends = accepted.stream()
                .map(f -> f.getRequesterId().equals(selfId) ? f.getAddresseeId() : f.getRequesterId())
                .map(friendId -> {
                    DailySteps todayEntry = dailyStepsRepository
                            .findByUserIdAndStepDate(friendId, today)
                            .orElse(null);
                    UserProfile profile = profileOf(friendId);
                    return FriendSummaryResponse.builder()
                            .friendUserId(friendId)
                            .fullName(displayName(profile))
                            .avatarId(profile != null ? profile.getAvatarId() : null)
                            .todaySteps(todayEntry != null ? todayEntry.getStepCount() : 0)
                            .todayActiveMinutes(todayEntry != null ? todayEntry.getActiveMinutes() : 0)
                            .build();
                })
                .collect(Collectors.toList());
        return FriendListResponse.builder().friends(friends).build();
    }

    @Transactional
    public void unfriend(String email, UUID friendUserId) {
        UUID selfId = requireUser(email).getId();
        int deleted = friendshipRepository.deleteByStatusBetween(selfId, friendUserId, FriendshipStatus.ACCEPTED);
        if (deleted == 0) {
            throw new IllegalArgumentException("Not friends with this user");
        }
        logger.info("Friendship removed between {} and {}", selfId, friendUserId);
    }

    private UserProfile profileOf(UUID userId) {
        return userProfileRepository.findById(userId).orElse(null);
    }

    private String displayName(UserProfile profile) {
        String name = profile != null ? profile.getFullName() : null;
        return (name != null && !name.isBlank()) ? name : "Unknown user";
    }

    private String fullNameOf(UUID userId) {
        return displayName(profileOf(userId));
    }

    private User requireUser(String email) {
        if (email == null || email.isEmpty()) {
            throw new IllegalArgumentException("Email cannot be empty");
        }
        return userRepository.findByEmail(email)
                .orElseThrow(() -> new IllegalArgumentException("User not found"));
    }

    /**
     * @return email của user đang đăng nhập, hoặc null nếu không ai đăng nhập. Xác thực ẩn
     *         danh (anonymous) được tính là chưa đăng nhập - {@code isAuthenticated()} vẫn
     *         trả về true đối với một {@link AnonymousAuthenticationToken}, có tên là
     *         "anonymousUser".
     */
    public String getCurrentUserEmail() {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null
                || !authentication.isAuthenticated()
                || authentication instanceof AnonymousAuthenticationToken) {
            return null;
        }
        return authentication.getName();
    }
}
