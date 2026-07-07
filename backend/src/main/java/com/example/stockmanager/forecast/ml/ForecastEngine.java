package com.example.stockmanager.forecast.ml;

import com.example.stockmanager.forecast.ForecastEngineResult;
import com.example.stockmanager.forecast.ForecastModelType;
import com.example.stockmanager.product.Product;

import java.util.List;

public interface ForecastEngine {

    ForecastModelType modelType();

    boolean supports(ForecastContext context);

    ForecastEngineResult predict(ForecastContext context);

    record ForecastContext(
            Product product,
            Long companyId,
            int currentStock,
            List<DailyDemand> dailyDemandSeries,
            long totalMovementCount
    ) {
    }

    record DailyDemand(
            java.time.LocalDate date,
            double quantity,
            int dayOfWeek,
            int month
    ) {
    }
}
