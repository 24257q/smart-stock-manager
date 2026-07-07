package com.example.stockmanager.forecast;

import java.time.LocalDate;

public record ForecastResponse(
        Long productId,
        String productName,
        int currentStock,
        int totalOutLast30Days,
        double averageDailyConsumption,
        Double estimatedDaysRemaining,
        int suggestedOrderQuantity,
        ForecastStatus status,
        String message,
        int totalOutLast90Days,
        String consumptionTrend,
        String forecastMethod,
        ForecastModelType forecastModelType,
        double expectedDemand30Days,
        double confidenceScore,
        String shortageRisk,
        LocalDate estimatedDepletionDate
) {
}
