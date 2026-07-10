package com.example.stockmanager.maps;

import java.time.Instant;
import java.util.List;

public record RouteResponse(
        long distanceMeters,
        long durationSeconds,
        List<RoutePoint> path,
        String summary,
        Instant estimatedArrival,
        int alternativesConsidered,
        boolean fromCache) {

    public RouteResponse withFromCache(boolean cached) {
        return new RouteResponse(
                distanceMeters,
                durationSeconds,
                path,
                summary,
                estimatedArrival,
                alternativesConsidered,
                cached);
    }
}
