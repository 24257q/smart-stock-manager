package com.example.stockmanager.operation;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;

public record OperationLineRequest(
        @NotNull Long productId,
        @NotNull @Positive Integer quantity) {
}
