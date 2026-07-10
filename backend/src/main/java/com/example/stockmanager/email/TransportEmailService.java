package com.example.stockmanager.email;

import com.example.stockmanager.transport.TransportTask;
import com.example.stockmanager.transport.TransportTaskItem;
import com.example.stockmanager.transport.TransportTaskItemRepository;
import com.example.stockmanager.transport.TransportTaskType;
import com.example.stockmanager.user.Role;
import com.example.stockmanager.user.User;
import com.example.stockmanager.user.UserRepository;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;

@Service
public class TransportEmailService {

    private static final DateTimeFormatter FORMATTER = DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm");

    private final EmailService emailService;
    private final EmailDedupService emailDedupService;
    private final UserRepository userRepository;
    private final TransportTaskItemRepository transportTaskItemRepository;

    public TransportEmailService(
            EmailService emailService,
            EmailDedupService emailDedupService,
            UserRepository userRepository,
            TransportTaskItemRepository transportTaskItemRepository) {
        this.emailService = emailService;
        this.emailDedupService = emailDedupService;
        this.userRepository = userRepository;
        this.transportTaskItemRepository = transportTaskItemRepository;
    }

    public void notifyTransportersOfNewTask(TransportTask task) {
        Long companyId = task.getCompany().getId();
        String reference = taskReference(task);
        String body = buildNewTaskBody(task, reference);
        String subject = "New transport task - " + reference;

        for (User transporter : findTransporters(companyId)) {
            emailDedupService.trySendOnce(
                    companyId,
                    transporter.getEmail(),
                    EmailNotificationKind.TRANSPORT_NEW,
                    "TransportTask",
                    task.getId(),
                    () -> emailService.send(transporter.getEmail(), subject, body));
        }
    }

    public void notifyCreatorTaskAccepted(TransportTask task, User transporter) {
        User creator = task.getCreatedBy();
        if (creator == null || creator.getEmail() == null) {
            return;
        }
        String reference = taskReference(task);
        String subject = "Your delivery has been accepted";
        String body = """
                %s has been accepted.

                Reference: %s
                Transporter: %s %s
                Date and time: %s
                """.formatted(
                reference,
                reference,
                transporter.getFirstName(),
                transporter.getLastName(),
                FORMATTER.format(LocalDateTime.now()));

        emailDedupService.trySendOnce(
                task.getCompany().getId(),
                creator.getEmail(),
                EmailNotificationKind.TRANSPORT_ACCEPTED,
                "TransportTask",
                task.getId(),
                () -> emailService.send(creator.getEmail(), subject, body));
    }

    public void notifyCreatorTaskCompleted(TransportTask task, User transporter) {
        User creator = task.getCreatedBy();
        if (creator == null || creator.getEmail() == null) {
            return;
        }
        String reference = taskReference(task);
        String subject = "Your delivery has been completed";
        String body = """
                %s has been completed.

                Reference: %s
                Transporter: %s %s
                Completion time: %s
                """.formatted(
                reference,
                reference,
                transporter.getFirstName(),
                transporter.getLastName(),
                FORMATTER.format(LocalDateTime.now()));

        emailDedupService.trySendOnce(
                task.getCompany().getId(),
                creator.getEmail(),
                EmailNotificationKind.TRANSPORT_COMPLETED,
                "TransportTask",
                task.getId(),
                () -> emailService.send(creator.getEmail(), subject, body));
    }

    public void notifyCreatorTaskCancelled(TransportTask task, User transporter, String reason) {
        User creator = task.getCreatedBy();
        if (creator == null || creator.getEmail() == null) {
            return;
        }
        String reference = taskReference(task);
        String subject = "Transport cancelled - " + reference;
        String body = """
                %s was cancelled by the assigned transporter.

                Reference: %s
                Transporter: %s %s
                Cancellation reason: %s
                Date and time: %s
                """.formatted(
                reference,
                reference,
                transporter.getFirstName(),
                transporter.getLastName(),
                reason,
                FORMATTER.format(task.getCancelledAt() != null ? task.getCancelledAt() : LocalDateTime.now()));

        long cancelEntityId = cancelEmailEntityId(task);
        emailDedupService.trySendOnce(
                task.getCompany().getId(),
                creator.getEmail(),
                EmailNotificationKind.TRANSPORT_CANCELLED_CREATOR,
                "TransportTaskCancel",
                cancelEntityId,
                () -> emailService.send(creator.getEmail(), subject, body));
    }

    public void notifyTransportersTaskReavailable(TransportTask task, String reason) {
        Long companyId = task.getCompany().getId();
        String reference = taskReference(task);
        String subject = "Transport task available - " + reference;
        String body = """
                A transport task is available again because the previous transporter cancelled.

                Reference: %s
                Task type: %s
                Source: %s
                Destination: %s
                Products: %d
                Previous cancellation reason: %s
                Date and time: %s
                """.formatted(
                reference,
                task.getTaskType() == TransportTaskType.CLIENT_DELIVERY ? "Client delivery" : "Warehouse transfer",
                task.getSourceWarehouse().getName(),
                destinationLabel(task),
                productCount(task),
                reason,
                FORMATTER.format(task.getCancelledAt() != null ? task.getCancelledAt() : LocalDateTime.now()));

        long cancelEntityId = cancelEmailEntityId(task);
        for (User transporter : findTransporters(companyId)) {
            emailDedupService.trySendOnce(
                    companyId,
                    transporter.getEmail(),
                    EmailNotificationKind.TRANSPORT_REAVAILABLE,
                    "TransportTaskCancel",
                    cancelEntityId,
                    () -> emailService.send(transporter.getEmail(), subject, body));
        }
    }

    private long cancelEmailEntityId(TransportTask task) {
        long epoch = task.getCancelledAt() != null
                ? task.getCancelledAt().toEpochSecond(java.time.ZoneOffset.UTC)
                : System.currentTimeMillis() / 1000;
        return task.getId() * 1_000_000L + epoch % 1_000_000L;
    }

    private List<User> findTransporters(Long companyId) {
        return userRepository.findAllByCompanyId(companyId).stream()
                .filter(u -> u.getRole() == Role.STOCK_TRANSPORTER)
                .toList();
    }

    private String buildNewTaskBody(TransportTask task, String reference) {
        return """
                A new transport task requires your attention.

                Reference: %s
                Task type: %s
                Source: %s
                Destination: %s
                Number of products: %d
                Date and time: %s
                """.formatted(
                reference,
                task.getTaskType() == TransportTaskType.CLIENT_DELIVERY ? "Client delivery" : "Warehouse transfer",
                task.getSourceWarehouse().getName(),
                destinationLabel(task),
                productCount(task),
                FORMATTER.format(LocalDateTime.now()));
    }

    private int productCount(TransportTask task) {
        List<TransportTaskItem> items = transportTaskItemRepository.findByTransportTaskIdOrderByIdAsc(task.getId());
        return items.isEmpty() ? 1 : items.size();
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

    private String taskReference(TransportTask task) {
        String prefix = task.getTaskType() == TransportTaskType.CLIENT_DELIVERY ? "Delivery" : "Transfer";
        if (task.getOperation() != null) {
            return prefix + " #" + task.getOperation().getId();
        }
        return prefix + " #" + task.getId();
    }
}
