package com.example.stockmanager.warehouse;

import java.math.BigDecimal;

public record WarehouseMetricsResponse(
        Long warehouseId,
        String warehouseName,
        String location,
        int totalProducts,
        int totalUnits,
        BigDecimal totalStockValue,
        int lowStockCount,
        int understockCount,
        int overstockCount,
        int outOfStockCount,
        int healthyStockCount,
        double performanceScore,
        double turnoverRate30Days,
        String performanceLabel
) {
}
