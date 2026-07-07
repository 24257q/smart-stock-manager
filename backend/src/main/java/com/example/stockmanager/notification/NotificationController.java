package com.example.stockmanager.notification;

import com.example.stockmanager.common.ApiResponse;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.config.OpenApiConfig;
import com.example.stockmanager.realtime.RealtimeBroadcaster;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

import java.util.List;

@RestController
@RequestMapping("/api/notifications")
@Tag(name = "Notifications", description = "Advanced in-app and real-time notifications")
@SecurityRequirement(name = OpenApiConfig.BEARER_AUTH)
public class NotificationController {

    private final NotificationService notificationService;
    private final RealtimeBroadcaster broadcaster;
    private final CurrentUserService currentUserService;

    public NotificationController(
            NotificationService notificationService,
            RealtimeBroadcaster broadcaster,
            CurrentUserService currentUserService) {
        this.notificationService = notificationService;
        this.broadcaster = broadcaster;
        this.currentUserService = currentUserService;
    }

    @GetMapping
    @Operation(summary = "List all notifications for current company")
    public ApiResponse<List<NotificationResponse>> findAll(@RequestParam(required = false) Long companyId) {
        return ApiResponse.success(notificationService.findAll(companyId));
    }

    @GetMapping("/unread")
    @Operation(summary = "List unread notifications")
    public ApiResponse<List<NotificationResponse>> findUnread(@RequestParam(required = false) Long companyId) {
        return ApiResponse.success(notificationService.findUnread(companyId));
    }

    @PutMapping("/{id}/read")
    @Operation(summary = "Mark notification as read")
    public ApiResponse<NotificationResponse> markAsRead(@PathVariable Long id) {
        return ApiResponse.success("Notification marked as read", notificationService.markAsRead(id));
    }

    @GetMapping(value = "/stream", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
    @Operation(summary = "Real-time notification stream (SSE)")
    public SseEmitter stream() {
        Long companyId = currentUserService.requireCompanyId();
        return broadcaster.subscribe(companyId);
    }
}
