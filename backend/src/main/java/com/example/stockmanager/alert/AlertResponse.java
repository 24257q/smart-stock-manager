package com.example.stockmanager.alert;

import java.time.LocalDateTime;

public record AlertResponse(
        Long id,
        Long companyId,
        Long productId,
        String productName,
        Long warehouseId,
        String warehouseName,
        AlertType type,
        String message,
        boolean read,
        LocalDateTime createdAt
) {
}
