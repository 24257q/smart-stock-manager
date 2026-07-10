package com.example.stockmanager.transport;

import com.example.stockmanager.notification.NotificationService;
import com.example.stockmanager.notification.NotificationType;
import com.example.stockmanager.realtime.RealtimeBroadcaster;
import com.example.stockmanager.realtime.RealtimeEventTypes;
import com.example.stockmanager.user.User;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

@Service
public class TransportNotificationService {

    private static final DateTimeFormatter FORMATTER = DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm");

    private final NotificationService notificationService;
    private final RealtimeBroadcaster realtimeBroadcaster;

    public TransportNotificationService(
            NotificationService notificationService,
            RealtimeBroadcaster realtimeBroadcaster) {
        this.notificationService = notificationService;
        this.realtimeBroadcaster = realtimeBroadcaster;
    }

    public void notifyTransportersNewTask(TransportTask task) {
        String reference = taskReference(task);
        String title = "New transport task";
        String message = String.format(
                "%s is available. Source: %s → %s (%d product(s)).",
                reference,
                task.getSourceWarehouse().getName(),
                destinationLabel(task),
                productCountHint(task));
        createAndBroadcast(task, title, message);
    }

    public void notifyCreatorAccepted(TransportTask task, User transporter) {
        String reference = taskReference(task);
        String title = "Transport accepted";
        String message = String.format(
                "%s was accepted by %s %s on %s.",
                reference,
                transporter.getFirstName(),
                transporter.getLastName(),
                FORMATTER.format(LocalDateTime.now()));
        createAndBroadcast(task, title, message);
    }

    public void notifyCreatorCompleted(TransportTask task, User transporter) {
        String reference = taskReference(task);
        String title = "Transport completed";
        String message = String.format(
                "%s was completed by %s %s on %s.",
                reference,
                transporter.getFirstName(),
                transporter.getLastName(),
                FORMATTER.format(LocalDateTime.now()));
        createAndBroadcast(task, title, message);
    }

    public void notifyCreatorCancelled(TransportTask task, User transporter, String reason) {
        String reference = taskReference(task);
        String title = "Transport cancelled";
        String message = String.format(
                "%s was cancelled by %s %s. Reason: %s. Date: %s.",
                reference,
                transporter.getFirstName(),
                transporter.getLastName(),
                reason,
                FORMATTER.format(LocalDateTime.now()));
        createAndBroadcast(task, title, message);
    }

    public void notifyTransportersReavailable(TransportTask task, String reason) {
        String reference = taskReference(task);
        String title = "Transport task available";
        String message = String.format(
                "%s is available again after cancellation. Reason: %s. Date: %s.",
                reference,
                reason,
                FORMATTER.format(LocalDateTime.now()));
        createAndBroadcast(task, title, message);
    }

    private void createAndBroadcast(TransportTask task, String title, String message) {
        Long companyId = task.getCompany().getId();
        notificationService.create(
                companyId,
                NotificationType.TRANSPORT,
                title,
                message,
                "TransportTask",
                task.getId());
        realtimeBroadcaster.broadcast(companyId, RealtimeEventTypes.NOTIFICATION, java.util.Map.of(
                "transportTaskId", task.getId(),
                "title", title));
        realtimeBroadcaster.broadcast(companyId, RealtimeEventTypes.DASHBOARD_REFRESH, java.util.Map.of("reason", "transport"));
    }

    private String destinationLabel(TransportTask task) {
        if (task.getDestinationWarehouse() != null) {
            return task.getDestinationWarehouse().getName();
        }
        if (task.getClientName() != null) {
            return "Client: " + task.getClientName();
        }
        return "Client delivery";
    }

    private int productCountHint(TransportTask task) {
        return task.getQuantity() != null && task.getQuantity() > 0 ? task.getQuantity() : 1;
    }

    private String taskReference(TransportTask task) {
        String prefix = task.getTaskType() == TransportTaskType.CLIENT_DELIVERY ? "Delivery" : "Transfer";
        if (task.getOperation() != null) {
            return prefix + " #" + task.getOperation().getId();
        }
        return prefix + " #" + task.getId();
    }
}
