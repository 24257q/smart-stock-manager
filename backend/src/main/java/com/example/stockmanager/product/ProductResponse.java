package com.example.stockmanager.product;

import java.math.BigDecimal;
import java.time.LocalDateTime;

public record ProductResponse(
        Long id,
        Long companyId,
        Long categoryId,
        String categoryName,
        String name,
        String reference,
        String barcode,
        String qrCode,
        BigDecimal price,
        Integer minThreshold,
        String unit,
        String description,
        Boolean active,
        LocalDateTime createdAt,
        LocalDateTime updatedAt
) {
}
