package com.example.stockmanager.dashboard;

import java.math.BigDecimal;
import java.util.List;

public record DashboardKpiResponse(
        int totalProducts,
        int lowStockCount,
        int outOfStockCount,
        int unreadNotifications,
        int totalWarehouses,
        int totalCategories,
        BigDecimal inventoryValue,
        double inventoryHealthScore,
        double forecastAccuracy,
        int predictedStockouts,
        int productsToReorder,
        BigDecimal overstockValue,
        BigDecimal deadStockValue,
        double inventoryTurnover,
        double averageDailyDemand,
        double fillRate,
        double serviceLevel,
        String demandTrend,
        List<TrendPoint> demandTrendSeries
) {
    public record TrendPoint(String date, double outboundQuantity) {
    }
}
