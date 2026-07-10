package com.example.stockmanager.maps;

import org.springframework.stereotype.Service;

import java.time.Instant;
import java.util.List;
import java.util.Locale;

/**
 * Dedicated routing orchestration: cache lookup, Google Routes API, optimization, response mapping.
 * Keeps transport/business services free of routing details.
 */
@Service
public class DrivingRouteService {

    private final GoogleRoutesService googleRoutesService;
    private final RouteOptimizationService routeOptimizationService;
    private final RouteCacheService routeCacheService;

    public DrivingRouteService(
            GoogleRoutesService googleRoutesService,
            RouteOptimizationService routeOptimizationService,
            RouteCacheService routeCacheService) {
        this.googleRoutesService = googleRoutesService;
        this.routeOptimizationService = routeOptimizationService;
        this.routeCacheService = routeCacheService;
    }

    public RouteResponse computeOptimalRoute(
            double originLat,
            double originLng,
            double destinationLat,
            double destinationLng,
            boolean refresh) {
        String cacheKey = RouteCacheKey.forCoordinates(originLat, originLng, destinationLat, destinationLng);

        if (!refresh) {
            var cached = routeCacheService.get(cacheKey);
            if (cached.isPresent()) {
                return cached.get();
            }
        } else {
            routeCacheService.invalidate(cacheKey);
        }

        List<RouteCandidate> candidates = googleRoutesService.computeDrivingRoutes(
                originLat, originLng, destinationLat, destinationLng);
        RouteCandidate best = routeOptimizationService.selectBestRoute(candidates);
        RouteResponse response = toResponse(best, candidates.size());
        routeCacheService.put(cacheKey, response);
        return response;
    }

    private RouteResponse toResponse(RouteCandidate best, int alternativesConsidered) {
        Instant estimatedArrival = Instant.now().plusSeconds(best.durationSeconds());
        return new RouteResponse(
                best.distanceMeters(),
                best.durationSeconds(),
                best.path(),
                buildSummary(best),
                estimatedArrival,
                alternativesConsidered,
                false);
    }

    private String buildSummary(RouteCandidate route) {
        if (route.description() != null && !route.description().isBlank()) {
            return route.description().trim();
        }
        double distanceKm = route.distanceMeters() / 1000.0;
        long durationMinutes = Math.max(1, Math.round(route.durationSeconds() / 60.0));
        return String.format(
                Locale.FRANCE,
                "%.1f km • %d min",
                distanceKm,
                durationMinutes);
    }
}
