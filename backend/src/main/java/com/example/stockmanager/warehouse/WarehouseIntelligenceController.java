package com.example.stockmanager.warehouse;

import com.example.stockmanager.common.ApiResponse;
import com.example.stockmanager.config.OpenApiConfig;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/warehouse-intelligence")
@Tag(name = "Warehouse Intelligence", description = "Warehouse analytics, performance and redistribution suggestions")
@SecurityRequirement(name = OpenApiConfig.BEARER_AUTH)
public class WarehouseIntelligenceController {

    private final WarehouseIntelligenceService intelligenceService;

    public WarehouseIntelligenceController(WarehouseIntelligenceService intelligenceService) {
        this.intelligenceService = intelligenceService;
    }

    @GetMapping
    @Operation(summary = "Performance metrics for all warehouses")
    public ApiResponse<List<WarehouseMetricsResponse>> getAllMetrics(
            @RequestParam(required = false) Long companyId) {
        return ApiResponse.success(intelligenceService.getAllMetrics(companyId));
    }

    @GetMapping("/redistribution-suggestions")
    @Operation(summary = "Suggested stock redistributions between warehouses")
    public ApiResponse<List<RedistributionSuggestionResponse>> getRedistributionSuggestions(
            @RequestParam(required = false) Long companyId) {
        return ApiResponse.success(intelligenceService.getRedistributionSuggestions(companyId));
    }

    @GetMapping("/{warehouseId}")
    @Operation(summary = "Performance metrics for a single warehouse")
    public ApiResponse<WarehouseMetricsResponse> getMetrics(@PathVariable Long warehouseId) {
        return ApiResponse.success(intelligenceService.getMetrics(warehouseId));
    }
}
