package com.example.stockmanager.dashboard;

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
@RequestMapping("/api/dashboard")
@Tag(name = "Dashboard", description = "Enterprise dashboard KPIs")
@SecurityRequirement(name = OpenApiConfig.BEARER_AUTH)
public class DashboardController {

    private final DashboardKpiService dashboardKpiService;

    public DashboardController(DashboardKpiService dashboardKpiService) {
        this.dashboardKpiService = dashboardKpiService;
    }

    @GetMapping("/kpis")
    @Operation(summary = "Enterprise dashboard KPIs")
    public ApiResponse<DashboardKpiResponse> getKpis(@RequestParam(required = false) Long companyId) {
        return ApiResponse.success(dashboardKpiService.getKpis(companyId));
    }
}
