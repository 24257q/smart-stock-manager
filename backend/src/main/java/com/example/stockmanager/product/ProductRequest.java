package com.example.stockmanager.product;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;

import java.math.BigDecimal;

public record ProductRequest(
        @NotNull Long categoryId,
        @NotBlank String name,
        @NotBlank String reference,
        String barcode,
        String qrCode,
        @PositiveOrZero BigDecimal price,
        @PositiveOrZero Integer minThreshold,
        String unit,
        String description,
        Boolean active
) {
}
