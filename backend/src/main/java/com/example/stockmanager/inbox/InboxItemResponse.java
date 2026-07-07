package com.example.stockmanager.inbox;

import java.time.LocalDateTime;

public record InboxItemResponse(
        String sourceType,
        Long sourceId,
        InboxCategory category,
        InboxPriority priority,
        String type,
        String title,
        String message,
        Long productId,
        String productName,
        Long warehouseId,
        String warehouseName,
        boolean read,
        LocalDateTime createdAt
) {
}
