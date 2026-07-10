package com.example.stockmanager.maps;

import com.example.stockmanager.common.BadRequestException;
import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

class RouteOptimizationServiceTest {

    private final RouteOptimizationService service = new RouteOptimizationService();

    @Test
    void selectBestRoute_prefersShortestTravelTime() {
        RouteCandidate faster = candidate(10_000, 600, "Fast route");
        RouteCandidate slower = candidate(8_000, 900, "Short but slow");

        RouteCandidate selected = service.selectBestRoute(List.of(slower, faster));

        assertEquals(faster, selected);
    }

    @Test
    void selectBestRoute_prefersShorterDistanceWhenDurationTies() {
        RouteCandidate shorter = candidate(5_000, 600, "Shorter");
        RouteCandidate longer = candidate(8_000, 600, "Longer");

        RouteCandidate selected = service.selectBestRoute(List.of(longer, shorter));

        assertEquals(shorter, selected);
    }

    @Test
    void selectBestRoute_rejectsInaccessibleRoutes() {
        RouteCandidate invalid = new RouteCandidate(0, 0, List.of(new RoutePoint(1, 1)), "Invalid");

        assertThrows(BadRequestException.class, () -> service.selectBestRoute(List.of(invalid)));
    }

    private RouteCandidate candidate(long distanceMeters, long durationSeconds, String description) {
        return new RouteCandidate(
                distanceMeters,
                durationSeconds,
                List.of(
                        new RoutePoint(48.8566, 2.3522),
                        new RoutePoint(48.8600, 2.3600),
                        new RoutePoint(48.8700, 2.3700)),
                description);
    }
}
