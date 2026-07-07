package com.example.stockmanager.forecast.ml;

import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.forecast.ForecastEngineResult;
import com.example.stockmanager.forecast.ForecastModelType;
import com.example.stockmanager.forecast.ForecastResponse;
import com.example.stockmanager.forecast.ForecastStatus;
import com.example.stockmanager.product.Product;
import com.example.stockmanager.product.ProductService;
import com.example.stockmanager.stock.StockRepository;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class ForecastOrchestrator {

    private final ProductService productService;
    private final StockRepository stockRepository;
    private final CurrentUserService currentUserService;
    private final DemandTimeSeriesService timeSeriesService;
    private final List<ForecastEngine> engines;

    public ForecastOrchestrator(
            ProductService productService,
            StockRepository stockRepository,
            CurrentUserService currentUserService,
            DemandTimeSeriesService timeSeriesService,
            LinearRegressionForecastEngine mlEngine,
            MathematicalForecastEngine mathematicalEngine) {
        this.productService = productService;
        this.stockRepository = stockRepository;
        this.currentUserService = currentUserService;
        this.timeSeriesService = timeSeriesService;
        this.engines = List.of(mlEngine, mathematicalEngine);
    }

    public ForecastResponse forecast(Long productId) {
        Product product = productService.getAccessibleProduct(productId);
        Long companyId = product.getCompany().getId();

        if (!currentUserService.isSuperAdmin()) {
            currentUserService.assertCompanyAccess(companyId);
        }

        int currentStock = stockRepository.sumQuantityByProductIdAndCompanyId(productId, companyId);
        List<ForecastEngine.DailyDemand> series = timeSeriesService.buildDailySeries(companyId, productId);
        long movementCount = timeSeriesService.countMovements(companyId, productId);

        ForecastEngine.ForecastContext context = new ForecastEngine.ForecastContext(
                product, companyId, currentStock, series, movementCount);

        if (timeSeriesService.sumLast90Days(series) <= 0) {
            return insufficientData(product, currentStock, series);
        }

        for (ForecastEngine engine : engines) {
            if (engine.supports(context)) {
                ForecastEngineResult result = engine.predict(context);
                return toResponse(productId, product.getName(), currentStock, result);
            }
        }

        return insufficientData(product, currentStock, series);
    }

    private ForecastResponse insufficientData(Product product, int currentStock, List<ForecastEngine.DailyDemand> series) {
        return new ForecastResponse(
                product.getId(),
                product.getName(),
                currentStock,
                timeSeriesService.sumLast30Days(series),
                0,
                null,
                0,
                ForecastStatus.INSUFFICIENT_DATA,
                "Insufficient historical data",
                timeSeriesService.sumLast90Days(series),
                "STABLE",
                "Insufficient historical data",
                ForecastModelType.INSUFFICIENT_DATA,
                0,
                0,
                "UNKNOWN",
                null);
    }

    private ForecastResponse toResponse(
            Long productId,
            String productName,
            int currentStock,
            ForecastEngineResult r) {
        return new ForecastResponse(
                productId,
                productName,
                currentStock,
                r.totalOutLast30Days(),
                r.averageDailyConsumption(),
                r.estimatedDaysRemaining(),
                r.suggestedOrderQuantity(),
                r.status(),
                r.message(),
                r.totalOutLast90Days(),
                r.consumptionTrend(),
                r.forecastMethod(),
                r.modelType(),
                r.expectedDemand30Days(),
                r.confidenceScore(),
                r.shortageRisk(),
                r.estimatedDepletionDate());
    }
}
