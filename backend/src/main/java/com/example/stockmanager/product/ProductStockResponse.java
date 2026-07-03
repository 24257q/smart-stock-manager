package com.example.stockmanager.product;

public record ProductStockResponse(
        Long warehouseId,
        String warehouseName,
        Integer quantity
) {
}
