package com.example.stockmanager.audit;

import java.time.LocalDateTime;

public record AuditLogResponse(
        Long id,
        Long companyId,
        String companyName,
        Long userId,
        String userEmail,
        String userFullName,
        AuditAction action,
        String entityType,
        Long entityId,
        String description,
        String metadataJson,
        String ipAddress,
        LocalDateTime createdAt
) {
}
