package com.example.stockmanager.operation;

import com.example.stockmanager.movement.MovementType;
import com.example.stockmanager.movement.StockMovementResponse;

import java.time.LocalDateTime;
import java.util.List;

public record StockOperationResponse(
        Long id,
        Long companyId,
        MovementType type,
        String reason,
        boolean deliveryRequired,
        String clientName,
        String deliveryMapsUrl,
        Double deliveryLatitude,
        Double deliveryLongitude,
        Long transportTaskId,
        List<StockMovementResponse> movements,
        LocalDateTime createdAt) {
}
