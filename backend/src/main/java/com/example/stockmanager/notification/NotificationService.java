package com.example.stockmanager.notification;

import com.example.stockmanager.alert.AlertRepository;
import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.common.NotFoundException;
import com.example.stockmanager.company.Company;
import com.example.stockmanager.company.CompanyService;
import com.example.stockmanager.realtime.RealtimeBroadcaster;
import com.example.stockmanager.realtime.RealtimeEventTypes;
import com.example.stockmanager.user.User;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;

@Service
public class NotificationService {

    private final NotificationRepository notificationRepository;
    private final AlertRepository alertRepository;
    private final CurrentUserService currentUserService;
    private final CompanyService companyService;
    private final RealtimeBroadcaster realtimeBroadcaster;

    public NotificationService(
            NotificationRepository notificationRepository,
            AlertRepository alertRepository,
            CurrentUserService currentUserService,
            CompanyService companyService,
            RealtimeBroadcaster realtimeBroadcaster) {
        this.notificationRepository = notificationRepository;
        this.alertRepository = alertRepository;
        this.currentUserService = currentUserService;
        this.companyService = companyService;
        this.realtimeBroadcaster = realtimeBroadcaster;
    }

    @Transactional(readOnly = true)
    public List<NotificationResponse> findAll(Long requestedCompanyId) {
        Long companyId = resolveReadCompanyId(requestedCompanyId);
        return notificationRepository.findByDismissedFalseAndCompanyIdOrderByCreatedAtDesc(companyId).stream()
                .map(NotificationMapper::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<NotificationResponse> findUnread(Long requestedCompanyId) {
        Long companyId = resolveReadCompanyId(requestedCompanyId);
        return notificationRepository.findByReadFalseAndDismissedFalseAndCompanyIdOrderByCreatedAtDesc(companyId).stream()
                .map(NotificationMapper::toResponse)
                .toList();
    }

    @Transactional
    public NotificationResponse markAsRead(Long id) {
        Notification notification = getAccessibleNotification(id);
        notification.setRead(true);
        Notification saved = notificationRepository.save(notification);
        syncLinkedAlertRead(saved);
        return NotificationMapper.toResponse(saved);
    }

    @Transactional
    public NotificationResponse dismiss(Long id) {
        Notification notification = getAccessibleNotification(id);
        notification.setDismissed(true);
        notification.setRead(true);
        Notification saved = notificationRepository.save(notification);
        syncLinkedAlertDismissed(saved);
        return NotificationMapper.toResponse(saved);
    }

    @Transactional
    public void syncReadStateForEntity(Long companyId, String entityType, Long entityId, boolean read) {
        notificationRepository
                .findByCompanyIdAndEntityTypeAndEntityIdAndDismissedFalse(companyId, entityType, entityId)
                .forEach(notification -> {
                    notification.setRead(read);
                    notificationRepository.save(notification);
                });
    }

    @Transactional
    public void syncDismissedForEntity(Long companyId, String entityType, Long entityId) {
        notificationRepository
                .findByCompanyIdAndEntityTypeAndEntityIdAndDismissedFalse(companyId, entityType, entityId)
                .forEach(notification -> {
                    notification.setDismissed(true);
                    notification.setRead(true);
                    notificationRepository.save(notification);
                });
    }

    @Transactional
    public NotificationResponse create(
            Long companyId,
            NotificationType type,
            String title,
            String message,
            String entityType,
            Long entityId) {
        if (entityType != null && entityId != null) {
            if (type == NotificationType.LOW_STOCK || type == NotificationType.OUT_OF_STOCK) {
                var existing = notificationRepository
                        .findTopByCompanyIdAndTypeAndEntityTypeAndEntityIdAndDismissedFalseOrderByCreatedAtDesc(
                                companyId, type, entityType, entityId);
                if (existing.isPresent()) {
                    return NotificationMapper.toResponse(existing.get());
                }
            } else if (type != NotificationType.TRANSPORT) {
                LocalDateTime since = LocalDateTime.now().minusMinutes(10);
                var existing = notificationRepository
                        .findTopByCompanyIdAndEntityTypeAndEntityIdAndDismissedFalseAndCreatedAtAfterOrderByCreatedAtDesc(
                                companyId, entityType, entityId, since);
                if (existing.isPresent()) {
                    return NotificationMapper.toResponse(existing.get());
                }
            }
        }

        Company company = companyService.getCompanyOrThrow(companyId);

        Notification notification = new Notification();
        notification.setCompany(company);
        notification.setType(type);
        notification.setTitle(title);
        notification.setMessage(message);
        notification.setEntityType(entityType);
        notification.setEntityId(entityId);
        notification.setRead(false);
        notification.setDismissed(false);

        Notification saved = notificationRepository.save(notification);
        NotificationResponse response = NotificationMapper.toResponse(saved);
        if (type == NotificationType.LOW_STOCK || type == NotificationType.OUT_OF_STOCK) {
            org.slf4j.LoggerFactory.getLogger(NotificationService.class)
                    .info("{} notification saved (id={}, companyId={}, entityId={})",
                            type, saved.getId(), companyId, entityId);
        }
        realtimeBroadcaster.broadcast(companyId, RealtimeEventTypes.NOTIFICATION, response);
        return response;
    }

    private Notification getAccessibleNotification(Long id) {
        if (currentUserService.isSuperAdmin()) {
            return notificationRepository.findById(id)
                    .orElseThrow(() -> new NotFoundException("Notification not found"));
        }
        Long companyId = currentUserService.requireCompanyId();
        return notificationRepository.findByIdAndCompanyId(id, companyId)
                .orElseThrow(() -> new NotFoundException("Notification not found"));
    }

    private void syncLinkedAlertRead(Notification notification) {
        if (!"Alert".equals(notification.getEntityType()) || notification.getEntityId() == null) {
            return;
        }
        alertRepository
                .findByIdAndCompanyId(notification.getEntityId(), notification.getCompany().getId())
                .ifPresent(alert -> {
                    alert.setRead(true);
                    alertRepository.save(alert);
                });
    }

    private void syncLinkedAlertDismissed(Notification notification) {
        if (!"Alert".equals(notification.getEntityType()) || notification.getEntityId() == null) {
            return;
        }
        alertRepository
                .findByIdAndCompanyId(notification.getEntityId(), notification.getCompany().getId())
                .ifPresent(alert -> {
                    alert.setDismissed(true);
                    alert.setRead(true);
                    alertRepository.save(alert);
                });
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
