package com.example.stockmanager.alert;

import com.example.stockmanager.event.AfterCommitEventPublisher;
import com.example.stockmanager.event.AlertCreatedEvent;
import com.example.stockmanager.event.AlertReadEvent;
import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.common.NotFoundException;
import com.example.stockmanager.notification.NotificationService;
import com.example.stockmanager.product.Product;
import com.example.stockmanager.stock.Stock;
import com.example.stockmanager.stock.StockRepository;
import com.example.stockmanager.user.User;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class AlertService {

    private final AlertRepository alertRepository;
    private final StockRepository stockRepository;
    private final CurrentUserService currentUserService;
    private final AfterCommitEventPublisher eventPublisher;
    private final NotificationService notificationService;

    public AlertService(
            AlertRepository alertRepository,
            StockRepository stockRepository,
            CurrentUserService currentUserService,
            AfterCommitEventPublisher eventPublisher,
            NotificationService notificationService) {
        this.alertRepository = alertRepository;
        this.stockRepository = stockRepository;
        this.currentUserService = currentUserService;
        this.eventPublisher = eventPublisher;
        this.notificationService = notificationService;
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
        currentUserService.assertCanModify();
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
        currentUserService.assertCanModify();
        Alert alert = getAccessibleAlert(id);
        alert.setDismissed(true);
        alert.setRead(true);
        Alert saved = alertRepository.save(alert);
        notificationService.syncDismissedForEntity(
                saved.getCompany().getId(), "Alert", saved.getId());
        return AlertMapper.toResponse(saved);
    }

    @Transactional
    public void checkAndCreateLowStockAlert(Long productId, Long warehouseId) {
        Stock stock = stockRepository.findByProductIdAndWarehouseId(productId, warehouseId)
                .orElse(null);
        if (stock == null) {
            return;
        }

        Product product = stock.getProduct();
        Long companyId = stock.getCompany().getId();

        if (stock.getQuantity() <= product.getMinThreshold()) {
            if (!alertRepository.existsByProductIdAndWarehouseIdAndReadFalseAndDismissedFalseAndCompanyId(
                    productId, warehouseId, companyId)) {
                AlertType type = stock.getQuantity() == 0 ? AlertType.OUT_OF_STOCK : AlertType.LOW_STOCK;
                String message = stock.getQuantity() == 0
                        ? String.format(
                                "Out of stock: product %s has no units in %s.",
                                product.getName(),
                                stock.getWarehouse().getName())
                        : String.format(
                                "Low stock alert: product %s has quantity %d in %s. Minimum threshold is %d.",
                                product.getName(),
                                stock.getQuantity(),
                                stock.getWarehouse().getName(),
                                product.getMinThreshold());

                Alert alert = new Alert();
                alert.setCompany(stock.getCompany());
                alert.setProduct(product);
                alert.setWarehouse(stock.getWarehouse());
                alert.setType(type);
                alert.setMessage(message);
                alert.setRead(false);
                Alert saved = alertRepository.save(alert);

                User actor = resolveActor();
                eventPublisher.publish(new AlertCreatedEvent(
                        saved.getId(),
                        companyId,
                        type,
                        message,
                        actor.getId(),
                        actor.getEmail()));
            }
        }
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
