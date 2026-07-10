package com.example.stockmanager.alert;

import com.example.stockmanager.event.AfterCommitEventPublisher;
import com.example.stockmanager.event.AlertCreatedEvent;
import com.example.stockmanager.event.AlertReadEvent;
import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.common.NotFoundException;
import com.example.stockmanager.email.EmailDedupService;
import com.example.stockmanager.notification.NotificationService;
import com.example.stockmanager.product.Product;
import com.example.stockmanager.stock.Stock;
import com.example.stockmanager.stock.StockRepository;
import com.example.stockmanager.user.User;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Optional;

@Service
public class AlertService {

    private static final Logger log = LoggerFactory.getLogger(AlertService.class);

    private final AlertRepository alertRepository;
    private final StockRepository stockRepository;
    private final CurrentUserService currentUserService;
    private final AfterCommitEventPublisher eventPublisher;
    private final NotificationService notificationService;
    private final EmailDedupService emailDedupService;

    public AlertService(
            AlertRepository alertRepository,
            StockRepository stockRepository,
            CurrentUserService currentUserService,
            AfterCommitEventPublisher eventPublisher,
            NotificationService notificationService,
            EmailDedupService emailDedupService) {
        this.alertRepository = alertRepository;
        this.stockRepository = stockRepository;
        this.currentUserService = currentUserService;
        this.eventPublisher = eventPublisher;
        this.notificationService = notificationService;
        this.emailDedupService = emailDedupService;
    }

    @Transactional(readOnly = true)
    public List<AlertResponse> findAll(Long requestedCompanyId) {
        Long companyId = resolveReadCompanyId(requestedCompanyId);
        return alertRepository.findByDismissedFalseAndCompanyIdOrderByCreatedAtDesc(companyId).stream()
                .map(AlertMapper::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<AlertResponse> findUnread(Long requestedCompanyId) {
        Long companyId = resolveReadCompanyId(requestedCompanyId);
        return alertRepository.findByReadFalseAndDismissedFalseAndCompanyIdOrderByCreatedAtDesc(companyId).stream()
                .map(AlertMapper::toResponse)
                .toList();
    }

    @Transactional
    public AlertResponse markAsRead(Long id) {
        Alert alert = getAccessibleAlert(id);
        alert.setRead(true);
        Alert saved = alertRepository.save(alert);
        notificationService.syncReadStateForEntity(
                alert.getCompany().getId(), "Alert", alert.getId(), true);
        User actor = currentUserService.getCurrentUser();
        eventPublisher.publish(new AlertReadEvent(
                id,
                alert.getCompany().getId(),
                "Alert marked as read: " + alert.getMessage(),
                actor.getId(),
                actor.getEmail()));
        return AlertMapper.toResponse(saved);
    }

    @Transactional
    public AlertResponse dismiss(Long id) {
        Alert alert = getAccessibleAlert(id);
        alert.setDismissed(true);
        alert.setRead(true);
        Alert saved = alertRepository.save(alert);
        notificationService.syncDismissedForEntity(
                saved.getCompany().getId(), "Alert", saved.getId());
        clearStockEmailDedup(saved);
        return AlertMapper.toResponse(saved);
    }

    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public void checkAndCreateLowStockAlert(Long productId, Long warehouseId) {
        Stock stock = stockRepository.findByProductIdAndWarehouseId(productId, warehouseId)
                .orElse(null);
        if (stock == null) {
            log.info("Stock level check skipped: no stock row for product {} warehouse {}",
                    productId, warehouseId);
            return;
        }

        Product product = stock.getProduct();
        Long companyId = stock.getCompany().getId();
        int quantity = stock.getQuantity();
        int threshold = product.getMinThreshold();

        if (quantity > threshold) {
            log.info("Stock above threshold for product {} in warehouse {} (qty={}, threshold={}) — resolving alerts",
                    product.getName(), stock.getWarehouse().getName(), quantity, threshold);
            resolveUnresolvedAlerts(productId, warehouseId, companyId);
            return;
        }

        AlertType newType = quantity == 0 ? AlertType.OUT_OF_STOCK : AlertType.LOW_STOCK;
        String message = buildAlertMessage(product, stock, quantity, threshold, newType);

        Optional<Alert> existing = alertRepository
                .findByProductIdAndWarehouseIdAndReadFalseAndDismissedFalseAndCompanyId(
                        productId, warehouseId, companyId);

        if (existing.isPresent()) {
            Alert alert = existing.get();
            if (alert.getType() != newType) {
                alert.setType(newType);
                alert.setMessage(message);
                alert.setRead(false);
                Alert saved = alertRepository.save(alert);
                log.info("{} notification upgraded for product {} warehouse {} (qty={}, threshold={})",
                        newType, product.getName(), stock.getWarehouse().getName(), quantity, threshold);
                publishAlertCreated(saved, companyId, newType, message);
            } else {
                log.debug("Unresolved {} alert already exists for product {} warehouse {}",
                        newType, product.getName(), stock.getWarehouse().getName());
            }
            return;
        }

        Alert alert = new Alert();
        alert.setCompany(stock.getCompany());
        alert.setProduct(product);
        alert.setWarehouse(stock.getWarehouse());
        alert.setType(newType);
        alert.setMessage(message);
        alert.setRead(false);
        Alert saved = alertRepository.save(alert);
        log.info("{} alert created for product {} warehouse {} (qty={}, threshold={})",
                newType, product.getName(), stock.getWarehouse().getName(), quantity, threshold);
        publishAlertCreated(saved, companyId, newType, message);
    }

    private void resolveUnresolvedAlerts(Long productId, Long warehouseId, Long companyId) {
        List<Alert> unresolved = alertRepository
                .findByProductIdAndWarehouseIdAndDismissedFalseAndCompanyId(productId, warehouseId, companyId);
        for (Alert alert : unresolved) {
            alert.setDismissed(true);
            alert.setRead(true);
            alertRepository.save(alert);
            notificationService.syncDismissedForEntity(companyId, "Alert", alert.getId());
            clearStockEmailDedup(alert);
        }
    }

    private void clearStockEmailDedup(Alert alert) {
        long stockEntityId = alert.getProduct().getId() * 1_000_000L + alert.getWarehouse().getId();
        emailDedupService.clearStockAlerts(stockEntityId);
    }

    private void publishAlertCreated(Alert saved, Long companyId, AlertType type, String message) {
        User actor = resolveActor();
        eventPublisher.publishAfterCommit(() -> new AlertCreatedEvent(
                saved.getId(),
                companyId,
                type,
                message,
                actor.getId(),
                actor.getEmail()));
    }

    private String buildAlertMessage(
            Product product, Stock stock, int quantity, int threshold, AlertType type) {
        if (type == AlertType.OUT_OF_STOCK) {
            return String.format(
                    "Rupture de stock : le produit %s n'a plus d'unités dans %s.",
                    product.getName(),
                    stock.getWarehouse().getName());
        }
        return String.format(
                "Stock faible : le produit %s a une quantité de %d dans %s. Seuil minimum : %d.",
                product.getName(),
                quantity,
                stock.getWarehouse().getName(),
                threshold);
    }

    private User resolveActor() {
        try {
            return currentUserService.getCurrentUser();
        } catch (Exception ex) {
            User system = new User();
            system.setEmail("system@stockmanager");
            return system;
        }
    }

    private Alert getAccessibleAlert(Long id) {
        if (currentUserService.isSuperAdmin()) {
            return alertRepository.findById(id)
                    .orElseThrow(() -> new NotFoundException("Alert not found"));
        }
        Long companyId = currentUserService.requireCompanyId();
        return alertRepository.findByIdAndCompanyId(id, companyId)
                .orElseThrow(() -> new NotFoundException("Alert not found"));
    }

    @Transactional(readOnly = true)
    public List<Long> findAllNonDismissedIds(Long requestedCompanyId) {
        Long companyId = resolveReadCompanyId(requestedCompanyId);
        return alertRepository.findByDismissedFalseAndCompanyId(companyId).stream()
                .map(Alert::getId)
                .toList();
    }

    private Long resolveReadCompanyId(Long requestedCompanyId) {
        if (currentUserService.isSuperAdmin()) {
            if (requestedCompanyId == null) {
                throw new BadRequestException("companyId query parameter is required for super admin");
            }
            return requestedCompanyId;
        }
        return currentUserService.requireCompanyId();
    }
}
