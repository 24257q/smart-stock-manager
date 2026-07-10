package com.example.stockmanager.maps;

import com.example.stockmanager.common.ApiResponse;
import com.example.stockmanager.config.OpenApiConfig;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotNull;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/maps")
@Validated
@Tag(name = "Maps", description = "Google Maps routing helpers")
@SecurityRequirement(name = OpenApiConfig.BEARER_AUTH)
public class MapsController {

    private final TransportRouteService transportRouteService;

    public MapsController(TransportRouteService transportRouteService) {
        this.transportRouteService = transportRouteService;
    }

    @GetMapping("/route")
    @Operation(summary = "Compute the optimal driving route between two GPS coordinates")
    public ApiResponse<RouteResponse> computeRoute(
            @RequestParam @NotNull @DecimalMin("-90.0") @DecimalMax("90.0") Double originLat,
            @RequestParam @NotNull @DecimalMin("-180.0") @DecimalMax("180.0") Double originLng,
            @RequestParam @NotNull @DecimalMin("-90.0") @DecimalMax("90.0") Double destinationLat,
            @RequestParam @NotNull @DecimalMin("-180.0") @DecimalMax("180.0") Double destinationLng,
            @RequestParam(defaultValue = "false") boolean refresh) {
        return ApiResponse.success(
                transportRouteService.computeRouteForCoordinates(
                        originLat, originLng, destinationLat, destinationLng, refresh));
    }
}
