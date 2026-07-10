package com.example.stockmanager.maps;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertThrows;

class GoogleMapsUrlResolverTest {

    private final GoogleMapsUrlResolver resolver =
            new GoogleMapsUrlResolver(new GoogleMapsProperties("test-key", 900));

    @Test
    void parseAtCoordinates() {
        double[] coords = resolver.resolveCoordinates(
                "https://www.google.com/maps/place/Casablanca/@33.5731,-7.5898,17z");
        assertEquals(33.5731, coords[0], 0.0001);
        assertEquals(-7.5898, coords[1], 0.0001);
    }

    @Test
    void parseQCoordinates() {
        double[] coords = resolver.resolveCoordinates(
                "https://maps.google.com/?q=33.5731,-7.5898");
        assertEquals(33.5731, coords[0], 0.0001);
        assertEquals(-7.5898, coords[1], 0.0001);
    }

    @Test
    void parseDataEncodedCoordinates() {
        double[] coords = GoogleMapsUrlResolver.extractCoordinates(
                "https://www.google.com/maps/place/Test/@33.5,-7.5,17z/data=!3d33.5731!4d-7.5898");
        assertNotNull(coords);
        assertEquals(33.5731, coords[0], 0.0001);
        assertEquals(-7.5898, coords[1], 0.0001);
    }

    @Test
    void acceptsShortUrlFormat() {
        org.junit.jupiter.api.Assertions.assertDoesNotThrow(
                () -> GoogleMapsUrlResolver.validateMapsUrl(
                        "https://maps.app.goo.gl/BB8JxQL6jKigLdHy9?g_st=ic"));
    }

    @Test
    void rejectsInvalidUrl() {
        assertThrows(
                com.example.stockmanager.common.BadRequestException.class,
                () -> resolver.resolveCoordinates("https://example.com/not-maps"));
    }
}
