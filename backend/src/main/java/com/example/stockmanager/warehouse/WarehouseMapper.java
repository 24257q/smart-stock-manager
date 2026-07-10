package com.example.stockmanager.warehouse;

public final class WarehouseMapper {

    private WarehouseMapper() {
    }

    public static WarehouseResponse toResponse(Warehouse warehouse) {
        return new WarehouseResponse(
                warehouse.getId(),
                warehouse.getCompany().getId(),
                warehouse.getName(),
                warehouse.getLocation(),
                warehouse.getLatitude(),
                warehouse.getLongitude(),
                warehouse.getActive(),
                warehouse.getCreatedAt(),
                warehouse.getUpdatedAt()
        );
    }
}
