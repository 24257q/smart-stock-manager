package com.example.stockmanager.forecast.ml;

import org.springframework.stereotype.Component;

import java.time.LocalDateTime;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.Supplier;

@Component
public class ForecastModelRegistry {

    private static final long RETRAIN_MOVEMENT_DELTA = 5;

    private final ConcurrentHashMap<String, TrainedModel> models = new ConcurrentHashMap<>();

    public double[] getOrTrain(String key, long movementCount, Supplier<double[]> trainer) {
        TrainedModel existing = models.get(key);
        if (existing == null || movementCount - existing.movementCountAtTraining() >= RETRAIN_MOVEMENT_DELTA) {
            double[] weights = trainer.get();
            double confidence = estimateConfidence(weights);
            models.put(key, new TrainedModel(weights, movementCount, confidence, LocalDateTime.now()));
            return weights;
        }
        return existing.weights();
    }

    public double confidence(String key) {
        TrainedModel model = models.get(key);
        return model != null ? model.confidence() : 0.5;
    }

    private double estimateConfidence(double[] weights) {
        double magnitude = 0;
        for (double w : weights) {
            magnitude += Math.abs(w);
        }
        return Math.min(0.95, 0.45 + Math.min(magnitude / 50.0, 0.5));
    }

    record TrainedModel(
            double[] weights,
            long movementCountAtTraining,
            double confidence,
            LocalDateTime trainedAt
    ) {
    }
}
