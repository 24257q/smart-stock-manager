package com.example.stockmanager.forecast;

import com.example.stockmanager.common.ApiResponse;
import com.example.stockmanager.config.OpenApiConfig;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/forecasts")
@Tag(name = "Forecasts", description = "Simple consumption-based stock forecasts")
@SecurityRequirement(name = OpenApiConfig.BEARER_AUTH)
public class ForecastController {

    private final ForecastService forecastService;

    public ForecastController(ForecastService forecastService) {
        this.forecastService = forecastService;
    }

    @GetMapping("/products/{productId}")
    @Operation(summary = "Product forecast", description = "Estimates days remaining based on OUT movements over the last 30 days.")
    public ApiResponse<ForecastResponse> getProductForecast(@PathVariable Long productId) {
        return ApiResponse.success(forecastService.getProductForecast(productId));
    }
}
