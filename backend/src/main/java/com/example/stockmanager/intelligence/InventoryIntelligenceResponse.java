package com.example.stockmanager.intelligence;

import java.math.BigDecimal;
import java.util.List;

public record InventoryIntelligenceResponse(
        double inventoryHealthScore,
        BigDecimal inventoryValue,
        BigDecimal overstockValue,
        BigDecimal deadStockValue,
        double inventoryTurnover,
        double averageDailyDemand,
        String demandTrend,
        List<ProductInsight> fastMovingProducts,
        List<ProductInsight> slowMovingProducts,
        List<ProductInsight> deadStockProducts,
        List<ProductInsight> overstockProducts,
        List<ProductInsight> understockProducts,
        List<ProductInsight> stockoutRiskProducts,
        List<ProductInsight> topConsumedProducts,
        List<ProductInsight> topPurchasedProducts,
        List<ProductInsight> frequentlyReorderedProducts,
        List<AbcItem> abcAnalysis
) {
    public record ProductInsight(
            Long productId,
            String productName,
            int currentStock,
            double metricValue,
            String label
    ) {
    }

    public record AbcItem(
            Long productId,
            String productName,
            char segment,
            double consumptionShare,
            double cumulativeShare
    ) {
    }
}
