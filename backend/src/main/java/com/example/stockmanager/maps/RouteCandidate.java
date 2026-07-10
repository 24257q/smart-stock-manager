package com.example.stockmanager.maps;

import java.util.List;

/**
 * A single driving route candidate returned by Google Routes API.
 * Supports future multi-stop routing by keeping waypoints external to this type.
 */
public record RouteCandidate(
        long distanceMeters,
        long durationSeconds,
        List<RoutePoint> path,
        String description) {
}
