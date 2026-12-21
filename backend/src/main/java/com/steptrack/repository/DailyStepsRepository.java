package com.steptrack.repository;

import com.steptrack.model.DailySteps;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface DailyStepsRepository extends JpaRepository<DailySteps, UUID> {
    Optional<DailySteps> findByUserIdAndStepDate(UUID userId, LocalDate stepDate);
    List<DailySteps> findByUserIdAndStepDateGreaterThanEqualOrderByStepDateAsc(UUID userId, LocalDate from);
    void deleteByUserId(UUID userId);

    /**
     * Tổng số bước của {@code userId} trong khoảng [from, to] (bao gồm cả hai đầu) - dùng
     * cho leaderboard bạn bè. Một scalar aggregate không có GROUP BY luôn trả về đúng một
     * hàng kể cả khi không có hàng {@code daily_steps} nào khớp (SUM lúc đó là NULL,
     * COALESCE biến nó thành 0) - đây là chủ đích, để một người bạn không có hoạt động nào
     * trong kỳ vẫn xuất hiện trong bảng xếp hạng với 0 điểm thay vì bị âm thầm loại bỏ.
     * KHÔNG "tối ưu" thành một query GROUP BY user_id cho nhiều user cùng lúc - cách đó sẽ
     * bỏ sót hoàn toàn những user không có hàng nào khớp, tái tạo lại đúng cái bug mà cách
     * làm này đang tránh.
     */
    @Query("SELECT COALESCE(SUM(d.stepCount), 0) FROM DailySteps d "
            + "WHERE d.userId = :userId AND d.stepDate BETWEEN :from AND :to")
    int sumStepsBetween(@Param("userId") UUID userId, @Param("from") LocalDate from, @Param("to") LocalDate to);
}
