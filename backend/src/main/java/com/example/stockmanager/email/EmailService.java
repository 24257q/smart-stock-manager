package com.example.stockmanager.email;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.stereotype.Service;

@Service
public class EmailService {

    private static final Logger log = LoggerFactory.getLogger(EmailService.class);

    private final JavaMailSender mailSender;
    private final EmailProperties emailProperties;

    public EmailService(JavaMailSender mailSender, EmailProperties emailProperties) {
        this.mailSender = mailSender;
        this.emailProperties = emailProperties;
    }

    public boolean send(String to, String subject, String body) {
        if (!emailProperties.isEnabled()) {
            log.info("Email disabled — would send to {}: {}", to, subject);
            return false;
        }
        if (to == null || to.isBlank()) {
            log.warn("Email not sent: missing recipient for subject '{}'", subject);
            return false;
        }
        try {
            SimpleMailMessage message = new SimpleMailMessage();
            message.setFrom(emailProperties.getFrom());
            message.setTo(to);
            message.setSubject(subject);
            message.setText(body);
            mailSender.send(message);
            log.info("Email sent to {}: {}", to, subject);
            return true;
        } catch (Exception ex) {
            log.error("Failed to send email to {} (subject: {}): {}", to, subject, ex.getMessage(), ex);
            return false;
        }
    }
}
