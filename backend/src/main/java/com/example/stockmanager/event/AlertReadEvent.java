package com.example.stockmanager.event;

public record AlertReadEvent(
        Long alertId,
        Long companyId,
        String message,
        Long userId,
        String userEmail
) {
}
