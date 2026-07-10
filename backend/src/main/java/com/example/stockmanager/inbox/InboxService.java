package com.example.stockmanager.inbox;

import com.example.stockmanager.alert.AlertResponse;
import com.example.stockmanager.alert.AlertService;
import com.example.stockmanager.alert.AlertType;
import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.notification.NotificationResponse;
import com.example.stockmanager.notification.NotificationService;
import com.example.stockmanager.notification.NotificationType;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

@Service
public class InboxService {

    private final AlertService alertService;
    private final NotificationService notificationService;
    private final CurrentUserService currentUserService;

    public InboxService(
            AlertService alertService,
            NotificationService notificationService,
            CurrentUserService currentUserService) {
        this.alertService = alertService;
        this.notificationService = notificationService;
        this.currentUserService = currentUserService;
    }

    @Transactional(readOnly = true)
    public List<InboxItemResponse> findAll(Long requestedCompanyId, InboxCategory categoryFilter) {
        currentUserService.assertNotStockTransporter();
        return mergeInbox(requestedCompanyId, categoryFilter, false);
    }

    @Transactional(readOnly = true)
    public List<InboxItemResponse> findUnread(Long requestedCompanyId, InboxCategory categoryFilter) {
        currentUserService.assertNotStockTransporter();
        return mergeInbox(requestedCompanyId, categoryFilter, true);
    }

    @Transactional(readOnly = true)
    public long countUnread(Long requestedCompanyId, InboxCategory categoryFilter) {
        currentUserService.assertNotStockTransporter();
        return mergeInbox(requestedCompanyId, categoryFilter, true).size();
    }

    @Transactional
    public InboxItemResponse markAsRead(String sourceType, Long sourceId) {
        if ("ALERT".equalsIgnoreCase(sourceType)) {
            AlertResponse alert = alertService.markAsRead(sourceId);
            return fromAlert(alert);
        }
        if ("NOTIFICATION".equalsIgnoreCase(sourceType)) {
            NotificationResponse notification = notificationService.markAsRead(sourceId);
            return fromNotification(notification);
        }
        throw new BadRequestException("Unknown inbox source type: " + sourceType);
    }

    @Transactional
    public InboxItemResponse dismiss(String sourceType, Long sourceId) {
        if ("ALERT".equalsIgnoreCase(sourceType)) {
            AlertResponse alert = alertService.dismiss(sourceId);
            return fromAlert(alert);
        }
        if ("NOTIFICATION".equalsIgnoreCase(sourceType)) {
            NotificationResponse notification = notificationService.dismiss(sourceId);
            return fromNotification(notification);
        }
        throw new BadRequestException("Unknown inbox source type: " + sourceType);
    }

    @Transactional
    public int markAllUnreadAsRead(Long requestedCompanyId, InboxCategory categoryFilter) {
        List<InboxItemResponse> unread = findUnread(requestedCompanyId, categoryFilter);
        int count = 0;
        for (InboxItemResponse item : unread) {
            if (!item.read()) {
                markAsRead(item.sourceType(), item.sourceId());
                count++;
            }
        }
        return count;
    }

    private List<InboxItemResponse> mergeInbox(
            Long requestedCompanyId, InboxCategory categoryFilter, boolean unreadOnly) {
        List<AlertResponse> alerts = unreadOnly
                ? alertService.findUnread(requestedCompanyId)
                : alertService.findAll(requestedCompanyId);
        List<NotificationResponse> notifications = unreadOnly
                ? notificationService.findUnread(requestedCompanyId)
                : notificationService.findAll(requestedCompanyId);

        Set<Long> linkedAlertIds = new HashSet<>(alertService.findAllNonDismissedIds(requestedCompanyId));
        Set<String> dedupeKeys = new HashSet<>();
        List<InboxItemResponse> items = new ArrayList<>();

        for (AlertResponse alert : alerts) {
            String key = "ALERT:" + alert.id();
            if (dedupeKeys.add(key)) {
                InboxItemResponse item = fromAlert(alert);
                if (matchesCategory(item, categoryFilter)) {
                    items.add(item);
                }
            }
        }

        for (NotificationResponse notification : notifications) {
            if ("Alert".equals(notification.entityType())
                    && notification.entityId() != null
                    && linkedAlertIds.contains(notification.entityId())) {
                continue;
            }
            String key = "NOTIFICATION:" + notification.id();
            if (!dedupeKeys.add(key)) {
                continue;
            }
            InboxItemResponse item = fromNotification(notification);
            if (matchesCategory(item, categoryFilter)) {
                items.add(item);
            }
        }

        return items.stream()
                .sorted(Comparator.comparing(InboxItemResponse::createdAt, Comparator.nullsLast(Comparator.reverseOrder())))
                .toList();
    }

    private boolean matchesCategory(InboxItemResponse item, InboxCategory categoryFilter) {
        return categoryFilter == null || item.category() == categoryFilter;
    }

    private InboxItemResponse fromAlert(AlertResponse alert) {
        InboxPriority priority = alert.type() == AlertType.OUT_OF_STOCK
                ? InboxPriority.CRITICAL
                : alert.type() == AlertType.LOW_STOCK
                        ? InboxPriority.HIGH
                        : InboxPriority.NORMAL;

        return new InboxItemResponse(
                "ALERT",
                alert.id(),
                InboxCategory.ALERT,
                priority,
                alert.type().name(),
                alert.type() == AlertType.OUT_OF_STOCK ? "Rupture de stock" : "Stock faible",
                alert.message(),
                alert.productId(),
                alert.productName(),
                alert.warehouseId(),
                alert.warehouseName(),
                alert.read(),
                alert.createdAt());
    }

    private InboxItemResponse fromNotification(NotificationResponse notification) {
        InboxCategory category = mapCategory(notification.type());
        InboxPriority priority = mapPriority(notification.type());

        return new InboxItemResponse(
                "NOTIFICATION",
                notification.id(),
                category,
                priority,
                notification.type().name(),
                notification.title(),
                notification.message(),
                null,
                null,
                null,
                null,
                notification.read(),
                notification.createdAt());
    }

    private InboxCategory mapCategory(NotificationType type) {
        return switch (type) {
            case LOW_STOCK, OUT_OF_STOCK -> InboxCategory.ALERT;
            case STOCK_MOVEMENT -> InboxCategory.STOCK_MOVEMENT;
            case REDISTRIBUTION -> InboxCategory.REDISTRIBUTION;
            case TRANSPORT -> InboxCategory.SYSTEM;
            case SYSTEM -> InboxCategory.SYSTEM;
        };
    }

    private InboxPriority mapPriority(NotificationType type) {
        return switch (type) {
            case OUT_OF_STOCK -> InboxPriority.CRITICAL;
            case LOW_STOCK, REDISTRIBUTION -> InboxPriority.HIGH;
            case TRANSPORT -> InboxPriority.HIGH;
            case STOCK_MOVEMENT -> InboxPriority.NORMAL;
            case SYSTEM -> InboxPriority.LOW;
        };
    }
}
