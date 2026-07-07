package com.example.stockmanager.forecast;

import com.example.stockmanager.forecast.ml.ForecastOrchestrator;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class ForecastServiceTest {

    @Mock
    private ForecastOrchestrator forecastOrchestrator;

    @InjectMocks
    private ForecastService forecastService;

    @Test
    void getProductForecast_delegatesToOrchestrator() {
        ForecastResponse expected = new ForecastResponse(
                10L, "Cable", 50, 30, 1.0, 50.0, 0,
                ForecastStatus.SAFE, "Safe", 60, "STABLE", "ML",
                ForecastModelType.ML_PREDICTION, 30, 0.8, "LOW", null);
        when(forecastOrchestrator.forecast(10L)).thenReturn(expected);

        ForecastResponse response = forecastService.getProductForecast(10L);

        assertThat(response.forecastModelType()).isEqualTo(ForecastModelType.ML_PREDICTION);
        assertThat(response.productId()).isEqualTo(10L);
    }
}
