package com.example.stockmanager.warehouse;

public record RedistributionSuggestionResponse(
        Long productId,
        String productName,
        Long fromWarehouseId,
        String fromWarehouseName,
        int fromQuantity,
        Long toWarehouseId,
        String toWarehouseName,
        int toQuantity,
        int suggestedQuantity,
        int minThreshold,
        String reason
) {
}
