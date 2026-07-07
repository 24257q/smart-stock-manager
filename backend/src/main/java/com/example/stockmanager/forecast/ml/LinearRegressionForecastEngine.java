package com.example.stockmanager.forecast.ml;

import com.example.stockmanager.forecast.ForecastEngineResult;
import com.example.stockmanager.forecast.ForecastModelType;
import org.springframework.stereotype.Component;

import java.time.LocalDate;
import java.util.Arrays;
import java.util.List;

/**
 * Feature-based linear regression engine. Coefficients are learned from historical OUT demand.
 * Swappable with other {@link ForecastEngine} implementations (Random Forest, Prophet, etc.).
 */
@Component
public class LinearRegressionForecastEngine implements ForecastEngine {

    private static final int MIN_NON_ZERO_DAYS = 14;
    private static final int MIN_SERIES_DAYS = 30;
    private static final int FEATURE_COUNT = 8;

    private final DemandTimeSeriesService timeSeriesService;
    private final ForecastModelRegistry modelRegistry;

    public LinearRegressionForecastEngine(
            DemandTimeSeriesService timeSeriesService,
            ForecastModelRegistry modelRegistry) {
        this.timeSeriesService = timeSeriesService;
        this.modelRegistry = modelRegistry;
    }

    @Override
    public ForecastModelType modelType() {
        return ForecastModelType.ML_PREDICTION;
    }

    @Override
    public boolean supports(ForecastContext context) {
        List<DailyDemand> series = context.dailyDemandSeries();
        return series.size() >= MIN_SERIES_DAYS
                && timeSeriesService.countNonZeroDays(series) >= MIN_NON_ZERO_DAYS;
    }

    @Override
    public ForecastEngineResult predict(ForecastContext context) {
        String modelKey = context.companyId() + ":" + context.product().getId();
        List<DailyDemand> series = context.dailyDemandSeries();

        double[] weights = modelRegistry.getOrTrain(
                modelKey,
                context.totalMovementCount(),
                () -> train(series));

        double[] recentFeatures = featuresForDate(LocalDate.now(), series);
        double predictedDaily = predict(weights, recentFeatures);
        if (predictedDaily < 0) {
            predictedDaily = 0;
        }

        double expected30 = 0;
        LocalDate cursor = LocalDate.now().plusDays(1);
        for (int i = 0; i < 30; i++) {
            double[] f = featuresForDate(cursor, series);
            expected30 += predict(weights, f);
            cursor = cursor.plusDays(1);
        }
        double adjustedDaily = expected30 / 30.0;
        String trend = timeSeriesService.computeTrend(series);
        double confidence = modelRegistry.confidence(modelKey);

        return MathematicalForecastEngine.buildResult(
                context.currentStock(),
                timeSeriesService.sumLast30Days(series),
                timeSeriesService.sumLast90Days(series),
                predictedDaily,
                adjustedDaily,
                trend,
                ForecastModelType.ML_PREDICTION,
                "ML prediction: linear regression on demand features (auto-retrained)",
                confidence);
    }

    private double[] train(List<DailyDemand> series) {
        double[] weights = new double[FEATURE_COUNT];
        Arrays.fill(weights, 0);
        weights[0] = series.stream().mapToDouble(DailyDemand::quantity).average().orElse(0);

        double learningRate = 0.01;
        int epochs = 200;
        for (int epoch = 0; epoch < epochs; epoch++) {
            for (DailyDemand day : series) {
                double[] x = featuresForDate(day.date(), series);
                double y = day.quantity();
                double pred = predict(weights, x);
                double error = pred - y;
                for (int i = 0; i < weights.length; i++) {
                    weights[i] -= learningRate * error * x[i];
                }
            }
        }
        return weights;
    }

    private double[] featuresForDate(LocalDate date, List<DailyDemand> series) {
        double dow = date.getDayOfWeek().getValue();
        double month = date.getMonthValue();
        double ma7 = movingAverage(series, date, 7);
        double ma14 = movingAverage(series, date, 14);
        double ma30 = movingAverage(series, date, 30);
        double lag1 = lag(series, date, 1);
        double lag7 = lag(series, date, 7);
        return new double[] {1.0, dow / 7.0, month / 12.0, ma7, ma14, ma30, lag1, lag7};
    }

    private double predict(double[] weights, double[] features) {
        double sum = 0;
        for (int i = 0; i < weights.length; i++) {
            sum += weights[i] * features[i];
        }
        return sum;
    }

    private double movingAverage(List<DailyDemand> series, LocalDate date, int window) {
        LocalDate start = date.minusDays(window);
        double sum = series.stream()
                .filter(d -> d.date().isAfter(start) && !d.date().isAfter(date))
                .mapToDouble(DailyDemand::quantity)
                .sum();
        return sum / window;
    }

    private double lag(List<DailyDemand> series, LocalDate date, int days) {
        LocalDate target = date.minusDays(days);
        return series.stream()
                .filter(d -> d.date().equals(target))
                .mapToDouble(DailyDemand::quantity)
                .findFirst()
                .orElse(0);
    }
}
