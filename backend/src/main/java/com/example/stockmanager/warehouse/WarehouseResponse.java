package com.example.stockmanager.warehouse;

import java.time.LocalDateTime;

public record WarehouseResponse(
        Long id,
        Long companyId,
        String name,
        String location,
        Double latitude,
        Double longitude,
        Boolean active,
        LocalDateTime createdAt,
        LocalDateTime updatedAt
) {
}
