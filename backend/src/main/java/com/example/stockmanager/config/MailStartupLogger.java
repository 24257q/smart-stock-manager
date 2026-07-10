package com.example.stockmanager.config;

import com.example.stockmanager.email.EmailProperties;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

@Component
public class MailStartupLogger {

    private static final Logger log = LoggerFactory.getLogger(MailStartupLogger.class);

    private final EmailProperties emailProperties;

    @Value("${spring.mail.host:}")
    private String mailHost;

    @Value("${spring.mail.username:}")
    private String mailUsername;

    public MailStartupLogger(EmailProperties emailProperties) {
        this.emailProperties = emailProperties;
    }

    @EventListener(ApplicationReadyEvent.class)
    public void logMailConfiguration() {
        if (!emailProperties.isEnabled()) {
            log.info("Mail notifications are disabled (app.mail.enabled=false)");
            return;
        }
        if (mailUsername == null || mailUsername.isBlank()) {
            log.warn("Mail is enabled but spring.mail.username is empty — emails will fail until MAIL_USERNAME is set");
            return;
        }
        log.info("Mail ready: host={}, from={}, username={}", mailHost, emailProperties.getFrom(), mailUsername);
    }
}
