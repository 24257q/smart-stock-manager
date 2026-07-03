package com.example.stockmanager.movement;

import java.time.LocalDateTime;

public record StockMovementResponse(
        Long id,
        Long companyId,
        Long productId,
        String productName,
        String productReference,
        Long sourceWarehouseId,
        String sourceWarehouseName,
        Long destinationWarehouseId,
        String destinationWarehouseName,
        Long userId,
        String userFullName,
        MovementType type,
        Integer quantity,
        Integer previousQuantity,
        Integer newQuantity,
        String reason,
        LocalDateTime createdAt
) {
}
