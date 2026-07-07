package com.example.stockmanager.intelligence;

import com.example.stockmanager.common.ApiResponse;
import com.example.stockmanager.config.OpenApiConfig;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/inventory-intelligence")
@Tag(name = "Inventory Intelligence", description = "Company-wide inventory analytics and ABC analysis")
@SecurityRequirement(name = OpenApiConfig.BEARER_AUTH)
public class InventoryIntelligenceController {

    private final InventoryIntelligenceService inventoryIntelligenceService;

    public InventoryIntelligenceController(InventoryIntelligenceService inventoryIntelligenceService) {
        this.inventoryIntelligenceService = inventoryIntelligenceService;
    }

    @GetMapping
    @Operation(summary = "Inventory intelligence analytics")
    public ApiResponse<InventoryIntelligenceResponse> analyze(@RequestParam(required = false) Long companyId) {
        return ApiResponse.success(inventoryIntelligenceService.analyze(companyId));
    }
}
