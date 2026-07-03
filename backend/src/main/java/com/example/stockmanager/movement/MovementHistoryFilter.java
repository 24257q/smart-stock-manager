package com.example.stockmanager.movement;

import java.time.LocalDateTime;

public record MovementHistoryFilter(
        Long productId,
        Long warehouseId,
        MovementType type,
        Long userId,
        LocalDateTime startDate,
        LocalDateTime endDate
) {
}
