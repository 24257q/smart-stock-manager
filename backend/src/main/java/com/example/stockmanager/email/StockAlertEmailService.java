package com.example.stockmanager.email;

import com.example.stockmanager.alert.Alert;
import com.example.stockmanager.alert.AlertRepository;
import com.example.stockmanager.alert.AlertType;
import com.example.stockmanager.company.Company;
import com.example.stockmanager.stock.StockRepository;
import com.example.stockmanager.user.Role;
import com.example.stockmanager.user.User;
import com.example.stockmanager.user.UserRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;

@Service
public class StockAlertEmailService {

    private static final Logger log = LoggerFactory.getLogger(StockAlertEmailService.class);

    private static final DateTimeFormatter FORMATTER = DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm");

    private final EmailService emailService;
    private final EmailDedupService emailDedupService;
    private final UserRepository userRepository;
    private final AlertRepository alertRepository;
    private final StockRepository stockRepository;

    public StockAlertEmailService(
            EmailService emailService,
            EmailDedupService emailDedupService,
            UserRepository userRepository,
            AlertRepository alertRepository,
            StockRepository stockRepository) {
        this.emailService = emailService;
        this.emailDedupService = emailDedupService;
        this.userRepository = userRepository;
        this.alertRepository = alertRepository;
        this.stockRepository = stockRepository;
    }

    public void sendStockAlertEmails(Long alertId) {
        Alert alert = alertRepository.findByIdWithDetails(alertId).orElse(null);
        if (alert == null) {
            log.warn("Cannot send stock alert emails: alert {} not found", alertId);
            return;
        }

        Company company = alert.getCompany();
        Long companyId = company.getId();
        String productName = alert.getProduct().getName();
        String warehouseName = alert.getWarehouse().getName();
        int quantity = stockRepository
                .findByProductIdAndWarehouseIdAndCompanyId(
                        alert.getProduct().getId(), alert.getWarehouse().getId(), companyId)
                .map(s -> s.getQuantity())
                .orElse(0);
        int minThreshold = alert.getProduct().getMinThreshold();
        String timestamp = FORMATTER.format(LocalDateTime.now());
        String companyName = company.getName();

        EmailNotificationKind kind = alert.getType() == AlertType.OUT_OF_STOCK
                ? EmailNotificationKind.STOCK_OUT
                : EmailNotificationKind.STOCK_LOW;
        String subject = alert.getType() == AlertType.OUT_OF_STOCK
                ? "Rupture de stock — " + productName
                : "Stock faible — " + productName;

        String body = """
                %s

                Société : %s
                Produit : %s
                Entrepôt : %s
                Quantité actuelle : %d
                Seuil minimum : %d
                Date et heure : %s
                """.formatted(
                alert.getMessage(),
                companyName,
                productName,
                warehouseName,
                quantity,
                minThreshold,
                timestamp);

        Long stockEntityId = alert.getProduct().getId() * 1_000_000L + alert.getWarehouse().getId();
        List<User> recipients = findStockManagers(companyId);

        for (User user : recipients) {
            boolean sent = emailDedupService.trySendOnce(
                    companyId,
                    user.getEmail(),
                    kind,
                    "Stock",
                    stockEntityId,
                    () -> emailService.send(user.getEmail(), subject, body));
            if (sent) {
                log.info("Email sent to {} for {} alert on product {} ({})",
                        user.getEmail(), kind, productName, warehouseName);
            }
        }
    }

    private List<User> findStockManagers(Long companyId) {
        return userRepository.findAllByCompanyId(companyId).stream()
                .filter(u -> u.getRole() == Role.COMPANY_ADMIN || u.getRole() == Role.STOCK_MANAGER)
                .toList();
    }
}
