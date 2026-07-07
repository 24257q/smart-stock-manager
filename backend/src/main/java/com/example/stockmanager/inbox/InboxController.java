package com.example.stockmanager.inbox;

import com.example.stockmanager.common.ApiResponse;
import com.example.stockmanager.config.OpenApiConfig;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/inbox")
@Tag(name = "Inbox", description = "Unified notification center merging alerts and notifications")
@SecurityRequirement(name = OpenApiConfig.BEARER_AUTH)
public class InboxController {

    private final InboxService inboxService;

    public InboxController(InboxService inboxService) {
        this.inboxService = inboxService;
    }

    @GetMapping
    @Operation(summary = "List all inbox items (alerts + notifications, deduplicated)")
    public ApiResponse<List<InboxItemResponse>> findAll(
            @RequestParam(required = false) Long companyId,
            @RequestParam(required = false) InboxCategory category) {
        return ApiResponse.success(inboxService.findAll(companyId, category));
    }

    @GetMapping("/unread")
    @Operation(summary = "List unread inbox items")
    public ApiResponse<List<InboxItemResponse>> findUnread(
            @RequestParam(required = false) Long companyId,
            @RequestParam(required = false) InboxCategory category) {
        return ApiResponse.success(inboxService.findUnread(companyId, category));
    }

    @PutMapping("/{sourceType}/{sourceId}/read")
    @Operation(summary = "Mark an inbox item as read (sourceType: ALERT or NOTIFICATION)")
    public ApiResponse<InboxItemResponse> markAsRead(
            @PathVariable String sourceType,
            @PathVariable Long sourceId) {
        return ApiResponse.success("Inbox item marked as read", inboxService.markAsRead(sourceType, sourceId));
    }

    @PutMapping("/{sourceType}/{sourceId}/dismiss")
    @Operation(summary = "Dismiss an inbox item (removes from inbox)")
    public ApiResponse<InboxItemResponse> dismiss(
            @PathVariable String sourceType,
            @PathVariable Long sourceId) {
        return ApiResponse.success("Inbox item dismissed", inboxService.dismiss(sourceType, sourceId));
    }
}
