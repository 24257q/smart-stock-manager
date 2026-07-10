package com.example.stockmanager.maps;

import com.example.stockmanager.common.BadRequestException;
import org.springframework.stereotype.Service;

import java.util.Comparator;
import java.util.List;

/**
 * Selects the optimal driving route from Google Routes API candidates.
 * Priority: shortest travel time, then shortest distance, then road path quality.
 */
@Service
public class RouteOptimizationService {

    public RouteCandidate selectBestRoute(List<RouteCandidate> candidates) {
        if (candidates == null || candidates.isEmpty()) {
            throw new BadRequestException("No driving route found between the selected locations");
        }

        return candidates.stream()
                .filter(this::isAccessible)
                .min(Comparator
                        .comparingLong(RouteCandidate::durationSeconds)
                        .thenComparingLong(RouteCandidate::distanceMeters)
                        .thenComparingInt(this::pathQualityScore))
                .orElseThrow(() -> new BadRequestException("No accessible driving route found"));
    }

    private boolean isAccessible(RouteCandidate candidate) {
        return candidate.path() != null
                && candidate.path().size() >= 2
                && candidate.distanceMeters() > 0
                && candidate.durationSeconds() > 0;
    }

    /**
     * Prefer routes with denser road geometry when duration and distance tie.
     */
    private int pathQualityScore(RouteCandidate candidate) {
        return -candidate.path().size();
    }
}
