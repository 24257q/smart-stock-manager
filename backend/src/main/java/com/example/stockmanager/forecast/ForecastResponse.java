package com.example.stockmanager.forecast;

public record ForecastResponse(
        Long productId,
        String productName,
        int currentStock,
        int totalOutLast30Days,
        double averageDailyConsumption,
        Double estimatedDaysRemaining,
        int suggestedOrderQuantity,
        ForecastStatus status,
        String message
) {
}
