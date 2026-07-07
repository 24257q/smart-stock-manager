package com.example.stockmanager.event;

import com.example.stockmanager.audit.AuditAction;
import com.example.stockmanager.movement.MovementType;

public record StockMovementCompletedEvent(
        Long movementId,
        MovementType movementType,
        Integer quantity,
        Integer previousQuantity,
        Integer newQuantity,
        AuditAction auditAction,
        Long companyId,
        Long productId,
        String productName,
        String warehouseInfo,
        Long userId,
        String userEmail
) {
}
