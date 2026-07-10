package com.example.stockmanager.maps;

import org.springframework.stereotype.Service;

import java.util.Optional;
import java.util.concurrent.ConcurrentHashMap;

@Service
public class RouteCacheService {

    private final long ttlMillis;
    private final ConcurrentHashMap<String, CachedRouteEntry> cache = new ConcurrentHashMap<>();

    public RouteCacheService(GoogleMapsProperties properties) {
        this.ttlMillis = properties.cacheTtlSeconds() * 1000L;
    }

    public Optional<RouteResponse> get(String cacheKey) {
        CachedRouteEntry entry = cache.get(cacheKey);
        if (entry == null) {
            return Optional.empty();
        }
        if (isExpired(entry)) {
            cache.remove(cacheKey, entry);
            return Optional.empty();
        }
        return Optional.of(entry.response().withFromCache(true));
    }

    public void put(String cacheKey, RouteResponse response) {
        cache.put(cacheKey, new CachedRouteEntry(response.withFromCache(false), System.currentTimeMillis()));
    }

    public void invalidate(String cacheKey) {
        cache.remove(cacheKey);
    }

    private boolean isExpired(CachedRouteEntry entry) {
        return System.currentTimeMillis() - entry.cachedAtMillis() > ttlMillis;
    }

    private record CachedRouteEntry(RouteResponse response, long cachedAtMillis) {
    }
}
