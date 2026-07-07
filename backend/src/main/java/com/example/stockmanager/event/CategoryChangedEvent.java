package com.example.stockmanager.event;

import com.example.stockmanager.audit.AuditAction;

public record CategoryChangedEvent(
        AuditAction action,
        Long categoryId,
        String categoryName,
        String description,
        Long companyId,
        Long userId,
        String userEmail
) {
}
