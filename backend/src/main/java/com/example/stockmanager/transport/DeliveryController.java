package com.example.stockmanager.transport;

import com.example.stockmanager.common.ApiResponse;
import com.example.stockmanager.config.OpenApiConfig;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/deliveries")
@Tag(name = "Deliveries", description = "Client delivery workflow for transporters")
@SecurityRequirement(name = OpenApiConfig.BEARER_AUTH)
public class DeliveryController {

    private final TransportTaskService transportTaskService;

    public DeliveryController(TransportTaskService transportTaskService) {
        this.transportTaskService = transportTaskService;
    }

    @GetMapping
    @Operation(summary = "List client deliveries")
    public ApiResponse<List<TransportTaskResponse>> findAll(
            @RequestParam(required = false) Long companyId,
            @RequestParam(required = false) TransportStatus status) {
        return ApiResponse.success(transportTaskService.findDeliveries(companyId, status));
    }

    @GetMapping("/{id}")
    @Operation(summary = "Get delivery details")
    public ApiResponse<TransportTaskResponse> findById(@PathVariable Long id) {
        return ApiResponse.success(transportTaskService.findDeliveryById(id));
    }

    @PutMapping("/{id}/take")
    @Operation(summary = "Assign delivery to current transporter")
    public ApiResponse<TransportTaskResponse> take(@PathVariable Long id) {
        return ApiResponse.success("Delivery taken", transportTaskService.takeDelivery(id));
    }

    @PutMapping("/{id}/complete")
    @Operation(summary = "Confirm delivery finished (does not modify stock)")
    public ApiResponse<TransportTaskResponse> complete(@PathVariable Long id) {
        return ApiResponse.success("Delivery completed", transportTaskService.completeDelivery(id));
    }

    @PutMapping("/{id}/cancel")
    @Operation(summary = "Cancel an accepted delivery before completion (transporter only)")
    public ApiResponse<TransportTaskResponse> cancel(
            @PathVariable Long id,
            @Valid @RequestBody TransportCancelRequest request) {
        return ApiResponse.success("Delivery cancelled", transportTaskService.cancelDelivery(id, request));
    }
}
