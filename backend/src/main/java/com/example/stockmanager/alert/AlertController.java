package com.example.stockmanager.alert;

import com.example.stockmanager.common.ApiResponse;
import com.example.stockmanager.config.OpenApiConfig;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/alerts")
@Tag(name = "Alerts", description = "Low stock and system alerts")
@SecurityRequirement(name = OpenApiConfig.BEARER_AUTH)
public class AlertController {

    private final AlertService alertService;

    public AlertController(AlertService alertService) {
        this.alertService = alertService;
    }

    @GetMapping
    @Operation(summary = "List all alerts for current company")
    public ApiResponse<List<AlertResponse>> findAll(@RequestParam(required = false) Long companyId) {
        return ApiResponse.success(alertService.findAll(companyId));
    }

    @GetMapping("/unread")
    @Operation(summary = "List unread alerts")
    public ApiResponse<List<AlertResponse>> findUnread(@RequestParam(required = false) Long companyId) {
        return ApiResponse.success(alertService.findUnread(companyId));
    }

    @PutMapping("/{id}/read")
    @Operation(summary = "Mark alert as read")
    public ApiResponse<AlertResponse> markAsRead(@PathVariable Long id) {
        return ApiResponse.success("Alert marked as read", alertService.markAsRead(id));
    }
}
