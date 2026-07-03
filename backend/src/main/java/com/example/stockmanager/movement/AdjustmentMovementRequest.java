package com.example.stockmanager.movement;

import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;

public record AdjustmentMovementRequest(
        @NotNull Long productId,
        @NotNull Long warehouseId,
        @NotNull @Min(0) Integer newQuantity,
        String reason
) {
}
