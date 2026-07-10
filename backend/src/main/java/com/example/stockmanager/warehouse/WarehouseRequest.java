package com.example.stockmanager.warehouse;

import jakarta.validation.constraints.NotBlank;

public record WarehouseRequest(
        @NotBlank String name,
        String location,
        Double latitude,
        Double longitude,
        Boolean active
) {
}
