package com.example.stockmanager.maps;

import com.example.stockmanager.common.BadRequestException;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Service
public class GoogleRoutesService {

    private static final Logger log = LoggerFactory.getLogger(GoogleRoutesService.class);
    private static final String COMPUTE_ROUTES_URL =
            "https://routes.googleapis.com/directions/v2:computeRoutes";
    private static final String FIELD_MASK =
            "routes.duration,routes.distanceMeters,routes.polyline.encodedPolyline,routes.description,routes.routeLabels";

    private final GoogleMapsProperties properties;
    private final RestClient restClient;
    private final ObjectMapper objectMapper;

    public GoogleRoutesService(
            GoogleMapsProperties properties,
            RestClient restClient,
            ObjectMapper objectMapper) {
        this.properties = properties;
        this.restClient = restClient;
        this.objectMapper = objectMapper;
    }

    public List<RouteCandidate> computeDrivingRoutes(
            double originLat,
            double originLng,
            double destinationLat,
            double destinationLng) {
        if (properties.apiKey() == null || properties.apiKey().isBlank()) {
            throw new BadRequestException("Google Maps API key is not configured on the server");
        }

        Map<String, Object> body = buildRequestBody(originLat, originLng, destinationLat, destinationLng);

        try {
            String responseBody = restClient.post()
                    .uri(COMPUTE_ROUTES_URL)
                    .contentType(MediaType.APPLICATION_JSON)
                    .header("X-Goog-Api-Key", properties.apiKey())
                    .header("X-Goog-FieldMask", FIELD_MASK)
                    .body(body)
                    .retrieve()
                    .body(String.class);

            return parseResponse(responseBody);
        } catch (RestClientResponseException ex) {
            log.error("Google Routes API error: status={} body={}", ex.getStatusCode(), ex.getResponseBodyAsString(), ex);
            throw new BadRequestException(
                    "Le service d'itinéraire Google Maps est indisponible. Réessayez plus tard.");
        } catch (BadRequestException ex) {
            throw ex;
        } catch (Exception ex) {
            log.error("Failed to call Google Routes API for origin=({}, {}) destination=({}, {})",
                    originLat, originLng, destinationLat, destinationLng, ex);
            throw new BadRequestException(
                    "Le service d'itinéraire Google Maps est indisponible. Réessayez plus tard.");
        }
    }

    private Map<String, Object> buildRequestBody(
            double originLat,
            double originLng,
            double destinationLat,
            double destinationLng) {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("origin", latLngWaypoint(originLat, originLng));
        body.put("destination", latLngWaypoint(destinationLat, destinationLng));
        body.put("travelMode", "DRIVE");
        body.put("routingPreference", "TRAFFIC_AWARE");
        body.put("computeAlternativeRoutes", true);
        body.put("languageCode", "fr-FR");
        body.put("units", "METRIC");
        return body;
    }

    private Map<String, Object> latLngWaypoint(double latitude, double longitude) {
        return Map.of(
                "location",
                Map.of("latLng", Map.of("latitude", latitude, "longitude", longitude)));
    }

    private List<RouteCandidate> parseResponse(String responseBody) throws Exception {
        JsonNode root = objectMapper.readTree(responseBody);
        JsonNode routes = root.path("routes");
        if (!routes.isArray() || routes.isEmpty()) {
            throw new BadRequestException("Aucun itinéraire routier trouvé entre les emplacements sélectionnés");
        }

        List<RouteCandidate> candidates = new ArrayList<>();
        for (JsonNode route : routes) {
            candidates.add(parseRouteCandidate(route));
        }

        if (candidates.isEmpty()) {
            throw new BadRequestException("Aucun itinéraire routier trouvé entre les emplacements sélectionnés");
        }

        return candidates;
    }

    private RouteCandidate parseRouteCandidate(JsonNode route) throws Exception {
        long distanceMeters = route.path("distanceMeters").asLong(0);
        long durationSeconds = parseDurationSeconds(route.path("duration").asText(""));
        String encodedPolyline = route.path("polyline").path("encodedPolyline").asText("");
        String description = buildDescription(route);

        if (encodedPolyline.isBlank()) {
            throw new BadRequestException("Google Maps a retourné un tracé d'itinéraire vide");
        }

        List<RoutePoint> path = PolylineDecoder.decode(encodedPolyline);
        if (path.size() < 2) {
            throw new BadRequestException("Google Maps a retourné un tracé d'itinéraire invalide");
        }

        return new RouteCandidate(distanceMeters, durationSeconds, path, description);
    }

    private String buildDescription(JsonNode route) {
        String description = route.path("description").asText("");
        if (!description.isBlank()) {
            return description;
        }

        JsonNode labels = route.path("routeLabels");
        if (labels.isArray() && !labels.isEmpty()) {
            List<String> parts = new ArrayList<>();
            labels.forEach(label -> {
                String value = label.asText("");
                if (!value.isBlank()) {
                    parts.add(value);
                }
            });
            if (!parts.isEmpty()) {
                return String.join(" • ", parts);
            }
        }

        return "";
    }

    private long parseDurationSeconds(String duration) {
        if (duration == null || duration.isBlank()) {
            return 0;
        }
        String normalized = duration.endsWith("s") ? duration.substring(0, duration.length() - 1) : duration;
        try {
            return Math.round(Double.parseDouble(normalized));
        } catch (NumberFormatException ex) {
            return 0;
        }
    }
}
