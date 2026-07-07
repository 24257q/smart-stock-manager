package com.example.stockmanager.event;

import com.example.stockmanager.alert.AlertType;
import com.example.stockmanager.audit.AuditAction;
import com.example.stockmanager.audit.AuditLogService;
import com.example.stockmanager.notification.NotificationService;
import com.example.stockmanager.notification.NotificationType;
import com.example.stockmanager.realtime.RealtimeBroadcaster;
import com.example.stockmanager.realtime.RealtimeEventTypes;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.util.Map;

@Service
public class DomainEventProcessor {

    private static final Logger log = LoggerFactory.getLogger(DomainEventProcessor.class);

    private final AuditLogService auditLogService;
    private final NotificationService notificationService;
    private final RealtimeBroadcaster realtimeBroadcaster;

    public DomainEventProcessor(
            AuditLogService auditLogService,
            NotificationService notificationService,
            RealtimeBroadcaster realtimeBroadcaster) {
        this.auditLogService = auditLogService;
        this.notificationService = notificationService;
        this.realtimeBroadcaster = realtimeBroadcaster;
    }

    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public void handleStockMovementCompleted(StockMovementCompletedEvent event) {
        String description = String.format(
                "%s: %s qty=%d (%d -> %d) at %s",
                event.auditAction().name(),
                event.productName(),
                event.quantity(),
                event.previousQuantity(),
                event.newQuantity(),
                event.warehouseInfo());

        auditLogService.recordForEvent(
                event.auditAction(),
                "StockMovement",
                event.movementId(),
                description,
                event.companyId(),
                event.userId(),
                event.userEmail());

        notificationService.create(
                event.companyId(),
                NotificationType.STOCK_MOVEMENT,
                "Stock movement: " + event.auditAction().name(),
                description,
                "StockMovement",
                event.movementId());

        safeBroadcast(event.companyId(), RealtimeEventTypes.MOVEMENT_CREATED, Map.of(
                "movementId", event.movementId(),
                "productId", event.productId(),
                "type", event.movementType().name(),
                "quantity", event.quantity(),
                "newQuantity", event.newQuantity()));
        safeBroadcast(event.companyId(), RealtimeEventTypes.STOCK_UPDATED, Map.of(
                "productId", event.productId(),
                "newQuantity", event.newQuantity()));
        safeBroadcast(event.companyId(), RealtimeEventTypes.DASHBOARD_REFRESH, Map.of("reason", "stock_movement"));
    }

    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public void handleAlertCreated(AlertCreatedEvent event) {
        NotificationType notifType = event.type() == AlertType.OUT_OF_STOCK
                ? NotificationType.OUT_OF_STOCK
                : NotificationType.LOW_STOCK;
        String title = event.type() == AlertType.OUT_OF_STOCK ? "Out of stock" : "Low stock alert";

        var notification = notificationService.create(
                event.companyId(),
                notifType,
                title,
                event.message(),
                "Alert",
                event.alertId());

        auditLogService.recordForEvent(
                AuditAction.ALERT_CREATED,
                "Alert",
                event.alertId(),
                event.message(),
                event.companyId(),
                event.userId(),
                event.userEmail());

        safeBroadcast(event.companyId(), RealtimeEventTypes.ALERT_CREATED, notification);
        safeBroadcast(event.companyId(), RealtimeEventTypes.DASHBOARD_REFRESH, Map.of("reason", "alert_created"));
    }

    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public void handleAlertRead(AlertReadEvent event) {
        auditLogService.recordForEvent(
                AuditAction.ALERT_READ,
                "Alert",
                event.alertId(),
                event.message(),
                event.companyId(),
                event.userId(),
                event.userEmail());
    }

    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public void handleProductAudit(ProductAuditEvent event) {
        auditLogService.recordForEvent(
                event.action(),
                "Product",
                event.productId(),
                event.description(),
                event.companyId(),
                event.userId(),
                event.userEmail());

        String title = switch (event.action()) {
            case PRODUCT_CREATE -> "Produit créé";
            case PRODUCT_UPDATE -> "Produit modifié";
            case PRODUCT_DELETE -> "Produit supprimé";
            default -> "Produit";
        };

        notificationService.create(
                event.companyId(),
                NotificationType.SYSTEM,
                title,
                event.description(),
                "Product",
                event.productId());

        safeBroadcast(event.companyId(), RealtimeEventTypes.CATALOG_CHANGED, Map.of(
                "entity", "Product",
                "action", event.action().name(),
                "id", event.productId()));
        safeBroadcast(event.companyId(), RealtimeEventTypes.DASHBOARD_REFRESH,
                Map.of("reason", "product_" + event.action().name().toLowerCase()));
    }

    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public void handleCategoryChanged(CategoryChangedEvent event) {
        auditLogService.recordForEvent(
                event.action(),
                "Category",
                event.categoryId(),
                event.description(),
                event.companyId(),
                event.userId(),
                event.userEmail());

        String title = switch (event.action()) {
            case CATEGORY_CREATE -> "Catégorie créée";
            case CATEGORY_UPDATE -> "Catégorie modifiée";
            case CATEGORY_DELETE -> "Catégorie supprimée";
            default -> "Catégorie";
        };

        notificationService.create(
                event.companyId(),
                NotificationType.SYSTEM,
                title,
                event.description(),
                "Category",
                event.categoryId());

        safeBroadcast(event.companyId(), RealtimeEventTypes.CATALOG_CHANGED, Map.of(
                "entity", "Category",
                "action", event.action().name(),
                "id", event.categoryId()));
        safeBroadcast(event.companyId(), RealtimeEventTypes.DASHBOARD_REFRESH,
                Map.of("reason", "category_" + event.action().name().toLowerCase()));
    }

    private void safeBroadcast(Long companyId, String eventType, Object payload) {
        try {
            realtimeBroadcaster.broadcast(companyId, eventType, payload);
        } catch (Exception ex) {
            log.warn("Failed to broadcast {} for company {}: {}", eventType, companyId, ex.getMessage());
        }
    }
}
