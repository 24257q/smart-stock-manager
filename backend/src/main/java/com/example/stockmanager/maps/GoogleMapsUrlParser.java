package com.example.stockmanager.maps;

/**
 * @deprecated Use {@link GoogleMapsUrlResolver} bean instead.
 */
@Deprecated
public final class GoogleMapsUrlParser {

    private GoogleMapsUrlParser() {
    }

    public static double[] parseCoordinates(String mapsUrl) {
        throw new UnsupportedOperationException(
                "GoogleMapsUrlParser is deprecated — inject GoogleMapsUrlResolver instead");
    }
}
