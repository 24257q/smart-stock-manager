package com.example.stockmanager.maps;

import java.util.ArrayList;
import java.util.List;

final class PolylineDecoder {

    private PolylineDecoder() {
    }

    static List<RoutePoint> decode(String encoded) {
        List<RoutePoint> path = new ArrayList<>();
        int index = 0;
        int lat = 0;
        int lng = 0;

        while (index < encoded.length()) {
            int[] latResult = decodeValue(encoded, index);
            lat += latResult[0];
            index = latResult[1];

            int[] lngResult = decodeValue(encoded, index);
            lng += lngResult[0];
            index = lngResult[1];

            path.add(new RoutePoint(lat / 1E5, lng / 1E5));
        }

        return path;
    }

    private static int[] decodeValue(String encoded, int startIndex) {
        int result = 0;
        int shift = 0;
        int index = startIndex;

        while (index < encoded.length()) {
            int value = encoded.charAt(index++) - 63;
            result |= (value & 0x1F) << shift;
            shift += 5;
            if (value < 0x20) {
                break;
            }
        }

        int decoded = ((result & 1) != 0) ? ~(result >> 1) : (result >> 1);
        return new int[] {decoded, index};
    }
}
