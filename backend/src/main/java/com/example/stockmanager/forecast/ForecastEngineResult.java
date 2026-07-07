package com.example.stockmanager.forecast;

import java.time.LocalDate;

public record ForecastEngineResult(
        double averageDailyConsumption,
        double expectedDemand30Days,
        Double estimatedDaysRemaining,
        int suggestedOrderQuantity,
        ForecastStatus status,
        String message,
        int totalOutLast30Days,
        int totalOutLast90Days,
        String consumptionTrend,
        double confidenceScore,
        String shortageRisk,
        LocalDate estimatedDepletionDate,
        ForecastModelType modelType,
        String forecastMethod
) {
}
