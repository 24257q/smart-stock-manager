package com.example.stockmanager.movement;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;

public record TransferMovementRequest(
        @NotNull Long productId,
        @NotNull Long sourceWarehouseId,
        @NotNull Long destinationWarehouseId,
        @NotNull @Positive Integer quantity,
        String reason
) {
}
