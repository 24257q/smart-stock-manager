package com.example.stockmanager.operation;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;

import java.util.List;

public record BatchOutRequest(
        @NotNull Long sourceWarehouseId,
        @NotEmpty @Valid List<OperationLineRequest> lines,
        String reason,
        boolean deliveryRequired,
        String clientName,
        String deliveryMapsUrl) {
}
