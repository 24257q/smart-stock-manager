package com.example.stockmanager.notification;

import java.time.LocalDateTime;

public record NotificationResponse(
        Long id,
        Long companyId,
        Long userId,
        NotificationType type,
        String title,
        String message,
        String entityType,
        Long entityId,
        Boolean read,
        LocalDateTime createdAt
) {
}
