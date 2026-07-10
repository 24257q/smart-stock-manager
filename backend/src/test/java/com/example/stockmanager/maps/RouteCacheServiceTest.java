package com.example.stockmanager.maps;

import org.junit.jupiter.api.Test;

import java.time.Instant;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class RouteCacheServiceTest {

    @Test
    void get_returnsCachedRouteUntilInvalidated() {
        RouteCacheService cacheService = new RouteCacheService(new GoogleMapsProperties("test-key", 900));
        String key = RouteCacheKey.forCoordinates(48.1, 2.1, 48.2, 2.2);
        RouteResponse response = sampleRoute();

        cacheService.put(key, response);

        Optional<RouteResponse> cached = cacheService.get(key);
        assertTrue(cached.isPresent());
        assertTrue(cached.get().fromCache());
        assertEquals(response.distanceMeters(), cached.get().distanceMeters());
    }

    @Test
    void invalidate_forcesMissOnNextLookup() {
        RouteCacheService cacheService = new RouteCacheService(new GoogleMapsProperties("test-key", 900));
        String key = RouteCacheKey.forCoordinates(48.1, 2.1, 48.2, 2.2);
        cacheService.put(key, sampleRoute());

        cacheService.invalidate(key);

        assertFalse(cacheService.get(key).isPresent());
    }

    @Test
    void get_expiresEntriesAfterTtl() throws InterruptedException {
        RouteCacheService cacheService = new RouteCacheService(new GoogleMapsProperties("test-key", 1));
        String key = RouteCacheKey.forCoordinates(48.1, 2.1, 48.2, 2.2);
        cacheService.put(key, sampleRoute());

        Thread.sleep(1100);

        assertFalse(cacheService.get(key).isPresent());
    }

    private RouteResponse sampleRoute() {
        return new RouteResponse(
                12_000,
                900,
                List.of(new RoutePoint(48.8566, 2.3522), new RoutePoint(48.8700, 2.3700)),
                "12.0 km • 15 min",
                Instant.parse("2026-07-10T12:00:00Z"),
                2,
                false);
    }
}
