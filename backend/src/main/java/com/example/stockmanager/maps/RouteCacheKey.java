package com.example.stockmanager.maps;

import java.util.Locale;

/**
 * Cache key builder for point-to-point routes.
 * Can be extended later for ordered waypoint lists and multi-stop optimization.
 */
public final class RouteCacheKey {

    private RouteCacheKey() {
    }

    public static String forCoordinates(
            double originLat,
            double originLng,
            double destinationLat,
            double destinationLng) {
        return String.format(
                Locale.US,
                "%.6f,%.6f|%.6f,%.6f",
                originLat,
                originLng,
                destinationLat,
                destinationLng);
    }
}
