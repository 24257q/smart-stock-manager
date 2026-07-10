package com.example.stockmanager.maps;



import com.example.stockmanager.common.BadRequestException;

import org.slf4j.Logger;

import org.slf4j.LoggerFactory;

import org.springframework.stereotype.Component;



import java.io.IOException;

import java.net.URI;

import java.net.URLDecoder;

import java.net.http.HttpClient;

import java.net.http.HttpRequest;

import java.net.http.HttpResponse;

import java.nio.charset.StandardCharsets;

import java.time.Duration;

import java.util.regex.Matcher;

import java.util.regex.Pattern;



@Component

public class GoogleMapsUrlResolver {



    private static final Logger log = LoggerFactory.getLogger(GoogleMapsUrlResolver.class);



    private static final int MAX_REDIRECTS = 8;

    private static final Duration HTTP_TIMEOUT = Duration.ofSeconds(20);



    private static final Pattern AT_COORDS = Pattern.compile("@(-?\\d+\\.\\d+),(-?\\d+\\.\\d+)");

    private static final Pattern Q_COORDS = Pattern.compile("[?&]q=(-?\\d+\\.\\d+),(-?\\d+\\.\\d+)");

    private static final Pattern LL_COORDS = Pattern.compile("[?&]ll=(-?\\d+\\.\\d+),(-?\\d+\\.\\d+)");

    private static final Pattern PLACE_COORDS = Pattern.compile("/(-?\\d+\\.\\d+),(-?\\d+\\.\\d+)(?:[,/]|\\?)");

    private static final Pattern DATA_COORDS = Pattern.compile("!3d(-?\\d+\\.\\d+)!4d(-?\\d+\\.\\d+)");

    private static final Pattern CENTER_COORDS = Pattern.compile("[?&]center=(-?\\d+\\.\\d+),(-?\\d+\\.\\d+)");



    private final GoogleMapsProperties properties;

    private final HttpClient httpClient;



    public GoogleMapsUrlResolver(GoogleMapsProperties properties) {

        this.properties = properties;

        this.httpClient = HttpClient.newBuilder()
                .version(HttpClient.Version.HTTP_1_1)
                .followRedirects(HttpClient.Redirect.NEVER)
                .connectTimeout(HTTP_TIMEOUT)
                .build();

    }



    public double[] resolveCoordinates(String mapsUrl) {

        if (mapsUrl == null || mapsUrl.isBlank()) {

            throw new BadRequestException("Google Maps URL is required for delivery");

        }



        String trimmed = mapsUrl.trim();

        validateMapsUrl(trimmed);

        log.info("Resolving Google Maps URL: {}", trimmed);



        String decoded = URLDecoder.decode(trimmed, StandardCharsets.UTF_8);

        double[] direct = extractCoordinates(decoded);

        if (direct != null) {

            log.info("Extracted coordinates directly from URL: {}, {}", direct[0], direct[1]);

            return direct;

        }



        String resolvedUrl = resolveFinalUrl(trimmed);

        log.info("Resolved Google Maps redirect to: {}", resolvedUrl);

        decoded = URLDecoder.decode(resolvedUrl, StandardCharsets.UTF_8);

        double[] resolved = extractCoordinates(decoded);

        if (resolved != null) {

            log.info("Extracted coordinates from resolved URL: {}, {}", resolved[0], resolved[1]);

            return resolved;

        }



        double[] geocoded = geocodeFromResolvedUrl(resolvedUrl);

        if (geocoded != null) {

            log.info("Geocoded coordinates from resolved URL: {}, {}", geocoded[0], geocoded[1]);

            return geocoded;

        }



        throw new BadRequestException(

                "Impossible d'extraire les coordonnées GPS depuis ce lien Google Maps. "

                        + "Utilisez un lien de partage Google Maps valide (court ou complet).");

    }



    static void validateMapsUrl(String url) {

        String lower = url.toLowerCase();

        boolean isMapsLink = lower.contains("google.com/maps")

                || lower.contains("maps.google.com")

                || lower.contains("maps.app.goo.gl")

                || lower.contains("goo.gl/maps")

                || lower.contains("g.co/maps");

        if (!lower.startsWith("http://") && !lower.startsWith("https://")) {

            throw new BadRequestException("L'URL doit commencer par http:// ou https://");

        }

        if (!isMapsLink) {

            throw new BadRequestException(

                    "URL non reconnue. Collez un lien Google Maps (maps.app.goo.gl ou google.com/maps).");

        }

    }



    static double[] extractCoordinates(String input) {

        for (Pattern pattern : new Pattern[] {

                AT_COORDS, Q_COORDS, LL_COORDS, CENTER_COORDS, DATA_COORDS, PLACE_COORDS

        }) {

            double[] coords = match(input, pattern);

            if (coords != null) {

                return coords;

            }

        }

        return null;

    }



    String resolveFinalUrl(String url) {

        try {

            return followRedirects(URI.create(url), 0);

        } catch (BadRequestException ex) {

            throw ex;

        } catch (Exception ex) {

            log.error("Failed to resolve Google Maps short URL {}: {}", url, ex.getMessage(), ex);

            throw new BadRequestException(

                    "Impossible de résoudre le lien Google Maps. Vérifiez que le lien est accessible.");

        }

    }



    private String followRedirects(URI currentUri, int depth) throws IOException, InterruptedException {

        if (depth > MAX_REDIRECTS) {

            throw new BadRequestException("Trop de redirections pour ce lien Google Maps");

        }



        HttpRequest request = HttpRequest.newBuilder(currentUri)

                .timeout(HTTP_TIMEOUT)

                .header("User-Agent", "Mozilla/5.0 (compatible; SmartStockManager/1.0)")

                .header("Accept-Language", "fr-FR,fr;q=0.9")

                .GET()

                .build();



        HttpResponse<Void> response = httpClient.send(request, HttpResponse.BodyHandlers.discarding());

        int status = response.statusCode();



        if (status >= 300 && status < 400) {

            String location = response.headers().firstValue("location").orElse("");

            if (location.isBlank()) {

                return currentUri.toString();

            }

            URI nextUri = location.startsWith("http")

                    ? URI.create(location)

                    : currentUri.resolve(location);

            return followRedirects(nextUri, depth + 1);

        }



        return response.uri().toString();

    }



    private double[] geocodeFromResolvedUrl(String resolvedUrl) {

        if (properties.apiKey() == null || properties.apiKey().isBlank()) {

            return null;

        }



        String query = extractGeocodeQuery(resolvedUrl);

        if (query == null || query.isBlank()) {

            return null;

        }



        try {

            String geocodeUrl = "https://maps.googleapis.com/maps/api/geocode/json?address="

                    + java.net.URLEncoder.encode(query, StandardCharsets.UTF_8)

                    + "&key=" + properties.apiKey();



            HttpRequest request = HttpRequest.newBuilder(URI.create(geocodeUrl))

                    .timeout(HTTP_TIMEOUT)

                    .GET()

                    .build();



            HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString());

            log.debug("Geocoding API status={} for query={}", response.statusCode(), query);



            if (response.statusCode() != 200) {

                log.warn("Geocoding API HTTP {} for query {}", response.statusCode(), query);

                return null;

            }



            String body = response.body();

            if (body.contains("\"status\" : \"OK\"") || body.contains("\"status\":\"OK\"")) {

                Matcher latMatcher = Pattern.compile("\"lat\"\\s*:\\s*(-?\\d+\\.\\d+)").matcher(body);

                Matcher lngMatcher = Pattern.compile("\"lng\"\\s*:\\s*(-?\\d+\\.\\d+)").matcher(body);

                if (latMatcher.find() && lngMatcher.find()) {

                    return new double[] {

                            Double.parseDouble(latMatcher.group(1)),

                            Double.parseDouble(lngMatcher.group(1))

                    };

                }

            }

            log.warn("Geocoding API returned no results for query: {}", query);

            return null;

        } catch (Exception ex) {

            log.warn("Geocoding fallback failed for {}: {}", resolvedUrl, ex.getMessage());

            return null;

        }

    }



    private String extractGeocodeQuery(String resolvedUrl) {

        Matcher placeMatcher = Pattern.compile("/maps/place/([^/@?]+)").matcher(resolvedUrl);

        if (placeMatcher.find()) {

            return URLDecoder.decode(placeMatcher.group(1).replace('+', ' '), StandardCharsets.UTF_8);

        }



        Matcher qMatcher = Pattern.compile("[?&]q=([^&]+)").matcher(resolvedUrl);

        if (qMatcher.find()) {

            String q = URLDecoder.decode(qMatcher.group(1), StandardCharsets.UTF_8);

            if (!q.matches("-?\\d+\\.\\d+,-?\\d+\\.\\d+")) {

                return q;

            }

        }

        return null;

    }



    private static double[] match(String input, Pattern pattern) {

        Matcher matcher = pattern.matcher(input);

        if (matcher.find()) {

            return new double[] {

                Double.parseDouble(matcher.group(1)),

                Double.parseDouble(matcher.group(2))

            };

        }

        return null;

    }

}


