package com.example.stockmanager.email;

import com.example.stockmanager.company.Company;
import com.example.stockmanager.company.CompanyService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class EmailDedupService {

    private static final Logger log = LoggerFactory.getLogger(EmailDedupService.class);

    private final EmailNotificationLogRepository logRepository;
    private final CompanyService companyService;

    public EmailDedupService(
            EmailNotificationLogRepository logRepository,
            CompanyService companyService) {
        this.logRepository = logRepository;
        this.companyService = companyService;
    }

    @Transactional
    public boolean trySendOnce(
            Long companyId,
            String recipientEmail,
            EmailNotificationKind kind,
            String entityType,
            Long entityId,
            java.util.function.BooleanSupplier sendAction) {
        if (logRepository.existsByKindAndEntityTypeAndEntityIdAndRecipientEmail(
                kind, entityType, entityId, recipientEmail)) {
            log.debug("Skipping duplicate {} email to {} for {}#{}", kind, recipientEmail, entityType, entityId);
            return false;
        }

        if (!sendAction.getAsBoolean()) {
            log.warn("Email not logged for {} to {} — send failed ({}#{})", kind, recipientEmail, entityType, entityId);
            return false;
        }

        Company company = companyService.getCompanyOrThrow(companyId);
        EmailNotificationLog logEntry = new EmailNotificationLog();
        logEntry.setCompany(company);
        logEntry.setRecipientEmail(recipientEmail);
        logEntry.setKind(kind);
        logEntry.setEntityType(entityType);
        logEntry.setEntityId(entityId);
        logRepository.save(logEntry);
        return true;
    }

    @Transactional
    public void clearStockAlerts(Long stockId) {
        logRepository.deleteByEntityTypeAndEntityIdAndKindIn(
                "Stock",
                stockId,
                java.util.List.of(EmailNotificationKind.STOCK_LOW, EmailNotificationKind.STOCK_OUT));
    }
}
