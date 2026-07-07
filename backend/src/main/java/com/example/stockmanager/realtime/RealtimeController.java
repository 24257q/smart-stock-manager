package com.example.stockmanager.realtime;

import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.config.OpenApiConfig;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

@RestController
@RequestMapping("/api/realtime")
@Tag(name = "Realtime", description = "Real-time event stream for stock, alerts, and dashboard updates")
@SecurityRequirement(name = OpenApiConfig.BEARER_AUTH)
public class RealtimeController {

    private final RealtimeBroadcaster broadcaster;
    private final CurrentUserService currentUserService;

    public RealtimeController(RealtimeBroadcaster broadcaster, CurrentUserService currentUserService) {
        this.broadcaster = broadcaster;
        this.currentUserService = currentUserService;
    }

    @GetMapping(value = "/stream", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
    @Operation(summary = "Real-time event stream (SSE) for stock, movements, alerts, and dashboard")
    public SseEmitter stream() {
        Long companyId = currentUserService.requireCompanyId();
        return broadcaster.subscribe(companyId);
    }
}
