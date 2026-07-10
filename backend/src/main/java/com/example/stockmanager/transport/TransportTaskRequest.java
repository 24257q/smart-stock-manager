package com.example.stockmanager.transport;

import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;

public record TransportTaskRequest(
        @NotNull Long productId,
        @NotNull Long sourceWarehouseId,
        @NotNull Long destinationWarehouseId,
        @NotNull @Min(1) Integer quantity,
        String reason
) {
}
