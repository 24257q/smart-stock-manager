package com.example.stockmanager.transport;

import com.example.stockmanager.common.ApiResponse;
import com.example.stockmanager.config.OpenApiConfig;
import com.example.stockmanager.maps.RouteResponse;
import com.example.stockmanager.maps.TransportRouteService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/transports")
@Tag(name = "Transport Tasks", description = "Stock transport assignment workflow for transporters")
@SecurityRequirement(name = OpenApiConfig.BEARER_AUTH)
public class TransportTaskController {

    private final TransportTaskService transportTaskService;
    private final TransportRouteService transportRouteService;

    public TransportTaskController(
            TransportTaskService transportTaskService,
            TransportRouteService transportRouteService) {
        this.transportTaskService = transportTaskService;
        this.transportRouteService = transportRouteService;
    }

    @GetMapping
    @Operation(summary = "List transport tasks")
    public ApiResponse<List<TransportTaskResponse>> findAll(
            @RequestParam(required = false) Long companyId,
            @RequestParam(required = false) TransportStatus status) {
        return ApiResponse.success(transportTaskService.findAll(companyId, status));
    }

    @GetMapping("/{id}")
    @Operation(summary = "Get transport task details")
    public ApiResponse<TransportTaskResponse> findById(@PathVariable Long id) {
        return ApiResponse.success(transportTaskService.findById(id));
    }

    @GetMapping("/{id}/route")
    @Operation(summary = "Get optimal driving route between source and destination for a transport task")
    public ApiResponse<RouteResponse> getRoute(
            @PathVariable Long id,
            @RequestParam(defaultValue = "false") boolean refresh) {
        return ApiResponse.success(transportRouteService.getRouteForTransport(id, refresh));
    }

    @PostMapping
    @Operation(summary = "Create a transport task (does not move stock until completed by transporter)")
    public ApiResponse<TransportTaskResponse> create(
            @Valid @RequestBody TransportTaskRequest request,
            @RequestParam(required = false) Long companyId) {
        return ApiResponse.success(
                "Transport task created",
                transportTaskService.create(request, companyId));
    }

    @PostMapping("/{id}/take")
    @Operation(summary = "Take an available transport (transporter only)")
    public ApiResponse<TransportTaskResponse> take(@PathVariable Long id) {
        return ApiResponse.success("Transport taken", transportTaskService.take(id));
    }

    @PostMapping("/{id}/complete")
    @Operation(summary = "Complete warehouse transfer and execute stock movement for all products")
    public ApiResponse<TransportTaskResponse> complete(@PathVariable Long id) {
        return ApiResponse.success("Transport completed", transportTaskService.completeTransfer(id));
    }

    @PostMapping("/{id}/cancel")
    @Operation(summary = "Cancel an accepted transport before completion (transporter only)")
    public ApiResponse<TransportTaskResponse> cancel(
            @PathVariable Long id,
            @Valid @RequestBody TransportCancelRequest request) {
        return ApiResponse.success("Transport cancelled", transportTaskService.cancel(id, request));
    }
}
