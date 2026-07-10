package com.example.stockmanager.transport;

import java.time.LocalDateTime;
import java.util.List;

public record TransportTaskResponse(
        Long id,
        Long companyId,
        Long operationId,
        TransportTaskType taskType,
        Long productId,
        String productName,
        String productReference,
        Long sourceWarehouseId,
        String sourceWarehouseName,
        Double sourceLatitude,
        Double sourceLongitude,
        Long destinationWarehouseId,
        String destinationWarehouseName,
        Double destinationLatitude,
        Double destinationLongitude,
        String clientName,
        String deliveryMapsUrl,
        Double deliveryLatitude,
        Double deliveryLongitude,
        Integer quantity,
        String reason,
        TransportStatus status,
        Long createdByUserId,
        String createdByName,
        Long assignedUserId,
        String assignedUserName,
        Long stockMovementId,
        List<TransportTaskItemResponse> items,
        LocalDateTime assignedAt,
        LocalDateTime completedAt,
        String cancellationReason,
        LocalDateTime cancelledAt,
        String cancelledByName,
        LocalDateTime createdAt) {
}
