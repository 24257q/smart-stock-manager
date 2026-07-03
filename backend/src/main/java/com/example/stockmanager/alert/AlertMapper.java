package com.example.stockmanager.alert;

public final class AlertMapper {

    private AlertMapper() {
    }

    public static AlertResponse toResponse(Alert alert) {
        return new AlertResponse(
                alert.getId(),
                alert.getCompany().getId(),
                alert.getProduct().getId(),
                alert.getProduct().getName(),
                alert.getWarehouse().getId(),
                alert.getWarehouse().getName(),
                alert.getType(),
                alert.getMessage(),
                Boolean.TRUE.equals(alert.getRead()),
                alert.getCreatedAt()
        );
    }
}
