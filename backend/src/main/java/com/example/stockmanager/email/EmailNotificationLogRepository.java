package com.example.stockmanager.email;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface EmailNotificationLogRepository extends JpaRepository<EmailNotificationLog, Long> {

    boolean existsByKindAndEntityTypeAndEntityIdAndRecipientEmail(
            EmailNotificationKind kind, String entityType, Long entityId, String recipientEmail);

    void deleteByEntityTypeAndEntityIdAndKindIn(
            String entityType, Long entityId, List<EmailNotificationKind> kinds);
}
