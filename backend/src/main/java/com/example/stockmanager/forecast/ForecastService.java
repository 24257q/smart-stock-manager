package com.example.stockmanager.forecast;

import com.example.stockmanager.forecast.ml.ForecastOrchestrator;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ForecastService {

    private final ForecastOrchestrator forecastOrchestrator;

    public ForecastService(ForecastOrchestrator forecastOrchestrator) {
        this.forecastOrchestrator = forecastOrchestrator;
    }

    @Transactional(readOnly = true)
    public ForecastResponse getProductForecast(Long productId) {
        return forecastOrchestrator.forecast(productId);
    }
}
