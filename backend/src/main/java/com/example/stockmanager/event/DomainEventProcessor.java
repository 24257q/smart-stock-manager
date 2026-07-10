package com.example.stockmanager.event;

import com.example.stockmanager.alert.Alert;
import com.example.stockmanager.alert.AlertRepository;
import com.example.stockmanager.alert.AlertType;
import com.example.stockmanager.audit.AuditAction;
import com.example.stockmanager.audit.AuditLogService;
import com.example.stockmanager.email.StockAlertEmailService;
import com.example.stockmanager.notification.NotificationService;
import com.example.stockmanager.notification.NotificationType;
import com.example.stockmanager.stock.StockRepository;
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
    private final StockAlertEmailService stockAlertEmailService;
    private final AlertRepository alertRepository;
    private final StockRepository stockRepository;

    public DomainEventProcessor(
            AuditLogService auditLogService,
            NotificationService notificationService,
            RealtimeBroadcaster realtimeBroadcaster,
            StockAlertEmailService stockAlertEmailService,
            AlertRepository alertRepository,
            StockRepository stockRepository) {
        this.auditLogService = auditLogService;
        this.notificationService = notificationService;
        this.realtimeBroadcaster = realtimeBroadcaster;
        this.stockAlertEmailService = stockAlertEmailService;
        this.alertRepository = alertRepository;
        this.stockRepository = stockRepository;
    }

    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public void handleStockMovementCompleted(StockMovementCompletedEvent event) {
        String actionLabel = movementActionLabel(event.auditAction());
        String description = String.format(
                "%s : %s, quantité %d (%d → %d) — %s",
                actionLabel,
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
                "Mouvement de stock : " + actionLabel,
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
        Alert alert = alertRepository.findByIdWithDetails(event.alertId()).orElse(null);
        if (alert == null) {
            log.warn("Alert {} not found for notification creation", event.alertId());
            return;
        }

        NotificationType notifType = event.type() == AlertType.OUT_OF_STOCK
                ? NotificationType.OUT_OF_STOCK
                : NotificationType.LOW_STOCK;
        String title = event.type() == AlertType.OUT_OF_STOCK ? "Rupture de stock" : "Stock faible";
        String message = formatStockAlertNotificationMessage(alert);

        var notification = notificationService.create(
                event.companyId(),
                notifType,
                title,
                message,
                "Alert",
                event.alertId());

        log.info("{} in-app notification created for product {} warehouse {} (alertId={})",
                notifType,
                alert.getProduct().getName(),
                alert.getWarehouse().getName(),
                event.alertId());

        auditLogService.recordForEvent(
                AuditAction.ALERT_CREATED,
                "Alert",
                event.alertId(),
                message,
                event.companyId(),
                event.userId(),
                event.userEmail());

        safeBroadcast(event.companyId(), RealtimeEventTypes.ALERT_CREATED, notification);
        safeBroadcast(event.companyId(), RealtimeEventTypes.NOTIFICATION, notification);
        safeBroadcast(event.companyId(), RealtimeEventTypes.DASHBOARD_REFRESH, Map.of("reason", "alert_created"));

        try {
            stockAlertEmailService.sendStockAlertEmails(event.alertId());
        } catch (Exception ex) {
            log.warn("Failed to send stock alert emails for alert {}: {}", event.alertId(), ex.getMessage());
        }
    }

    private String formatStockAlertNotificationMessage(Alert alert) {
        int quantity = stockRepository
                .findByProductIdAndWarehouseIdAndCompanyId(
                        alert.getProduct().getId(),
                        alert.getWarehouse().getId(),
                        alert.getCompany().getId())
                .map(s -> s.getQuantity())
                .orElse(0);
        int threshold = alert.getProduct().getMinThreshold();
        String timestamp = alert.getCreatedAt() != null
                ? alert.getCreatedAt().toString()
                : java.time.LocalDateTime.now().toString();

        return """
                %s
                Produit: %s
                Entrepôt: %s
                Quantité actuelle: %d
                Seuil minimum: %d
                Société: %s
                Date: %s
                """.formatted(
                alert.getMessage(),
                alert.getProduct().getName(),
                alert.getWarehouse().getName(),
                quantity,
                threshold,
                alert.getCompany().getName(),
                timestamp).trim();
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

    private static String movementActionLabel(AuditAction action) {
        return switch (action) {
            case STOCK_IN -> "Entrée";
            case STOCK_OUT -> "Sortie";
            case STOCK_TRANSFER -> "Transfert";
            case STOCK_ADJUSTMENT -> "Ajustement";
            default -> action.name();
        };
    }
}
