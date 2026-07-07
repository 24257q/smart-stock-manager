package com.example.stockmanager.event;

import com.example.stockmanager.alert.AlertType;

public record AlertCreatedEvent(
        Long alertId,
        Long companyId,
        AlertType type,
        String message,
        Long userId,
        String userEmail
) {
}
