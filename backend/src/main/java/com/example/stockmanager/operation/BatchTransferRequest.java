package com.example.stockmanager.operation;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;

import java.util.List;

public record BatchTransferRequest(
        @NotNull Long sourceWarehouseId,
        @NotNull Long destinationWarehouseId,
        @NotEmpty @Valid List<OperationLineRequest> lines,
        String reason,
        boolean requestTransport) {
}
