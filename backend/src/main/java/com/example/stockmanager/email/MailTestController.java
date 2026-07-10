package com.example.stockmanager.email;

import com.example.stockmanager.common.ApiResponse;
import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.config.OpenApiConfig;
import com.example.stockmanager.user.User;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDateTime;
import java.util.Map;

@RestController
@RequestMapping("/api/mail")
@Tag(name = "Mail", description = "Email delivery verification")
@SecurityRequirement(name = OpenApiConfig.BEARER_AUTH)
public class MailTestController {

    private final EmailService emailService;
    private final EmailProperties emailProperties;
    private final CurrentUserService currentUserService;

    public MailTestController(
            EmailService emailService,
            EmailProperties emailProperties,
            CurrentUserService currentUserService) {
        this.emailService = emailService;
        this.emailProperties = emailProperties;
        this.currentUserService = currentUserService;
    }

    @PostMapping("/test")
    @Operation(summary = "Send a test email to verify SMTP configuration")
    public ApiResponse<Map<String, Object>> sendTestEmail(
            @RequestParam(required = false) String to) {
        currentUserService.assertCanModify();

        User user = currentUserService.getCurrentUser();
        String recipient = (to != null && !to.isBlank()) ? to.trim() : user.getEmail();

        String subject = "Smart Stock Manager - Test Email";
        String body = """
                This is a test email from Smart Stock Manager.

                If you received this message, SMTP is configured correctly.

                Sent at: %s
                From: %s
                """.formatted(LocalDateTime.now(), emailProperties.getFrom());

        boolean sent = emailService.send(recipient, subject, body);
        if (!sent) {
            throw new BadRequestException(
                    "Email send failed — check server logs for the full SMTP stack trace");
        }

        return ApiResponse.success(
                "Test email sent",
                Map.of(
                        "sent", true,
                        "recipient", recipient,
                        "from", emailProperties.getFrom()));
    }
}
