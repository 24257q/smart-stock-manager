package com.example.stockmanager.event;

import com.example.stockmanager.audit.AuditAction;

public record ProductAuditEvent(
        AuditAction action,
        Long productId,
        String description,
        Long companyId,
        Long userId,
        String userEmail
) {
}
