package com.example.stockmanager.stock;

import java.time.LocalDateTime;

public record StockResponse(
        Long id,
        Long companyId,
        Long productId,
        String productName,
        String productReference,
        String barcode,
        Long warehouseId,
        String warehouseName,
        Integer quantity,
        Integer minThreshold,
        boolean lowStock,
        LocalDateTime createdAt,
        LocalDateTime updatedAt
) {
}
