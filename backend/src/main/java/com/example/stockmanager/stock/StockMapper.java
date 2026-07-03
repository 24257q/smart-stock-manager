package com.example.stockmanager.stock;

public final class StockMapper {

    private StockMapper() {
    }

    public static StockResponse toResponse(Stock stock) {
        int minThreshold = stock.getProduct().getMinThreshold();
        int quantity = stock.getQuantity();
        return new StockResponse(
                stock.getId(),
                stock.getCompany().getId(),
                stock.getProduct().getId(),
                stock.getProduct().getName(),
                stock.getProduct().getReference(),
                stock.getProduct().getBarcode(),
                stock.getWarehouse().getId(),
                stock.getWarehouse().getName(),
                quantity,
                minThreshold,
                quantity <= minThreshold,
                stock.getCreatedAt(),
                stock.getUpdatedAt()
        );
    }
}
