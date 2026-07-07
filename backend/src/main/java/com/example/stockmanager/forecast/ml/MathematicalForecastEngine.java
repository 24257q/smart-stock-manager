package com.example.stockmanager.forecast.ml;

import com.example.stockmanager.forecast.ForecastEngineResult;
import com.example.stockmanager.forecast.ForecastModelType;
import com.example.stockmanager.forecast.ForecastStatus;
import org.springframework.stereotype.Component;

import java.util.List;

@Component
public class MathematicalForecastEngine implements ForecastEngine {

    private static final int FORECAST_HORIZON_DAYS = 30;
    private static final double RECENT_WEIGHT = 0.5;
    private static final double MID_WEIGHT = 0.3;
    private static final double OLD_WEIGHT = 0.2;

    private final DemandTimeSeriesService timeSeriesService;

    public MathematicalForecastEngine(DemandTimeSeriesService timeSeriesService) {
        this.timeSeriesService = timeSeriesService;
    }

    @Override
    public ForecastModelType modelType() {
        return ForecastModelType.MATHEMATICAL_ESTIMATE;
    }

    @Override
    public boolean supports(ForecastContext context) {
        return timeSeriesService.sumLast90Days(context.dailyDemandSeries()) > 0;
    }

    @Override
    public ForecastEngineResult predict(ForecastContext context) {
        List<DailyDemand> series = context.dailyDemandSeries();
        int totalOut30 = timeSeriesService.sumLast30Days(series);
        int totalOut90 = timeSeriesService.sumLast90Days(series);

        double recentDaily = averageForWindow(series, 30, 0);
        double midDaily = averageForWindow(series, 30, 30);
        double oldDaily = averageForWindow(series, 30, 60);
        double weightedDaily =
                (recentDaily * RECENT_WEIGHT) + (midDaily * MID_WEIGHT) + (oldDaily * OLD_WEIGHT);

        String trend = timeSeriesService.computeTrend(series);
        double trendMultiplier = switch (trend) {
            case "INCREASING" -> 1.1;
            case "DECREASING" -> 0.9;
            default -> 1.0;
        };
        double adjustedDaily = weightedDaily * trendMultiplier;
        return buildResult(
                context.currentStock(),
                totalOut30,
                totalOut90,
                weightedDaily,
                adjustedDaily,
                trend,
                ForecastModelType.MATHEMATICAL_ESTIMATE,
                "Mathematical estimate: weighted 90-day moving average with trend adjustment",
                0.55);
    }

    static ForecastEngineResult buildResult(
            int currentStock,
            int totalOut30,
            int totalOut90,
            double rawDaily,
            double adjustedDaily,
            String trend,
            ForecastModelType modelType,
            String method,
            double confidence) {
        double expected30 = adjustedDaily * 30;
        Double daysRemaining = adjustedDaily > 0 ? currentStock / adjustedDaily : null;
        int suggested = Math.max(0, (int) Math.ceil((adjustedDaily * 37) - currentStock));

        ForecastStatus status;
        String message;
        if (daysRemaining == null) {
            status = ForecastStatus.INSUFFICIENT_DATA;
            message = "Insufficient historical data";
        } else if (daysRemaining <= 7) {
            status = ForecastStatus.CRITICAL;
            message = String.format("Critical: %.1f days remaining (%s trend)", daysRemaining, trend.toLowerCase());
        } else if (daysRemaining <= 15) {
            status = ForecastStatus.WARNING;
            message = String.format("Warning: %.1f days remaining (%s trend)", daysRemaining, trend.toLowerCase());
        } else {
            status = ForecastStatus.SAFE;
            message = String.format("Safe: %.1f days remaining (%s trend)", daysRemaining, trend.toLowerCase());
        }

        String risk = shortageRisk(daysRemaining, confidence);
        java.time.LocalDate depletion = null;
        if (daysRemaining != null && adjustedDaily > 0) {
            long days = (long) Math.ceil(daysRemaining);
            depletion = java.time.LocalDate.now().plusDays(days);
        }

        return new ForecastEngineResult(
                round2(rawDaily),
                round2(expected30),
                daysRemaining != null ? round1(daysRemaining) : null,
                suggested,
                status,
                message,
                totalOut30,
                totalOut90,
                trend,
                round2(confidence),
                risk,
                depletion,
                modelType,
                method);
    }

    static String shortageRisk(Double daysRemaining, double confidence) {
        if (daysRemaining == null) {
            return "UNKNOWN";
        }
        if (daysRemaining <= 7) {
            return confidence >= 0.6 ? "HIGH" : "MEDIUM";
        }
        if (daysRemaining <= 15) {
            return "MEDIUM";
        }
        return "LOW";
    }

    private double averageForWindow(List<DailyDemand> series, int windowDays, int offsetFromEnd) {
        java.time.LocalDate end = java.time.LocalDate.now().minusDays(offsetFromEnd);
        java.time.LocalDate start = end.minusDays(windowDays - 1L);
        double sum = series.stream()
                .filter(d -> !d.date().isBefore(start) && !d.date().isAfter(end))
                .mapToDouble(DailyDemand::quantity)
                .sum();
        return sum / windowDays;
    }

    private static double round1(double v) {
        return Math.round(v * 10.0) / 10.0;
    }

    private static double round2(double v) {
        return Math.round(v * 100.0) / 100.0;
    }
}
