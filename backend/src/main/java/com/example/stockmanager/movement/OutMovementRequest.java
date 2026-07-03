package com.example.stockmanager.movement;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;

public record OutMovementRequest(
        @NotNull Long productId,
        @NotNull Long sourceWarehouseId,
        @NotNull @Positive Integer quantity,
        String reason
) {
}
