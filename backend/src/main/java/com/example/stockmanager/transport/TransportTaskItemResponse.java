package com.example.stockmanager.transport;

public record TransportTaskItemResponse(
        Long id,
        Long productId,
        String productName,
        String productReference,
        Integer quantity,
        Long stockMovementId) {
}
