package com.example.stockmanager.audit;

import com.example.stockmanager.user.User;

public final class AuditLogMapper {

    private AuditLogMapper() {
    }

    public static AuditLogResponse toResponse(AuditLog log) {
        User user = log.getUser();
        String fullName = user != null
                ? user.getFirstName() + " " + user.getLastName()
                : null;
        return new AuditLogResponse(
                log.getId(),
                log.getCompany() != null ? log.getCompany().getId() : null,
                log.getCompany() != null ? log.getCompany().getName() : null,
                user != null ? user.getId() : null,
                log.getUserEmail(),
                fullName,
                log.getAction(),
                log.getEntityType(),
                log.getEntityId(),
                log.getDescription(),
                log.getMetadataJson(),
                log.getIpAddress(),
                log.getCreatedAt()
        );
    }
}
