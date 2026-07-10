package com.example.stockmanager.maps;

import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties(prefix = "app.google.maps")
public record GoogleMapsProperties(String apiKey, long cacheTtlSeconds) {

    public GoogleMapsProperties {
        if (cacheTtlSeconds <= 0) {
            cacheTtlSeconds = 900;
        }
    }
}
