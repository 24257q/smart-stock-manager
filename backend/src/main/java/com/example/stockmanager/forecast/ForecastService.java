package com.example.stockmanager.forecast;

import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.movement.MovementType;
import com.example.stockmanager.movement.StockMovementRepository;
import com.example.stockmanager.product.Product;
import com.example.stockmanager.product.ProductService;
import com.example.stockmanager.stock.StockRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;

@Service
public class ForecastService {

    private final ProductService productService;
    private final StockRepository stockRepository;
    private final StockMovementRepository stockMovementRepository;
    private final CurrentUserService currentUserService;

    public ForecastService(
            ProductService productService,
            StockRepository stockRepository,
            StockMovementRepository stockMovementRepository,
            CurrentUserService currentUserService) {
        this.productService = productService;
        this.stockRepository = stockRepository;
        this.stockMovementRepository = stockMovementRepository;
        this.currentUserService = currentUserService;
    }

    @Transactional(readOnly = true)
    public ForecastResponse getProductForecast(Long productId) {
        Product product = productService.getAccessibleProduct(productId);
        Long companyId = product.getCompany().getId();

        if (!currentUserService.isSuperAdmin()) {
            currentUserService.assertCompanyAccess(companyId);
        }

        int currentStock = stockRepository.sumQuantityByProductIdAndCompanyId(productId, companyId);
        LocalDateTime since = LocalDateTime.now().minusDays(30);
        int totalOutLast30Days = stockMovementRepository.sumQuantityByCompanyIdAndProductIdAndTypeAndCreatedAtAfter(
                companyId, productId, MovementType.OUT, since);

        double averageDailyConsumption = totalOutLast30Days / 30.0;

        if (averageDailyConsumption <= 0) {
            return new ForecastResponse(
                    productId,
                    product.getName(),
                    currentStock,
                    totalOutLast30Days,
                    averageDailyConsumption,
                    null,
                    0,
                    ForecastStatus.INSUFFICIENT_DATA,
                    "Insufficient data: no outbound movements in the last 30 days"
            );
        }

        double estimatedDaysRemaining = currentStock / averageDailyConsumption;
        int suggestedOrderQuantity = Math.max(0,
                (int) Math.ceil((averageDailyConsumption * 30) - currentStock));

        ForecastStatus status;
        String message;
        if (estimatedDaysRemaining <= 7) {
            status = ForecastStatus.CRITICAL;
            message = String.format(
                    "Critical: estimated %.1f days of stock remaining based on last 30 days consumption",
                    estimatedDaysRemaining);
        } else if (estimatedDaysRemaining <= 15) {
            status = ForecastStatus.WARNING;
            message = String.format(
                    "Warning: estimated %.1f days of stock remaining based on last 30 days consumption",
                    estimatedDaysRemaining);
        } else {
            status = ForecastStatus.SAFE;
            message = String.format(
                    "Safe: estimated %.1f days of stock remaining based on last 30 days consumption",
                    estimatedDaysRemaining);
        }

        return new ForecastResponse(
                productId,
                product.getName(),
                currentStock,
                totalOutLast30Days,
                averageDailyConsumption,
                estimatedDaysRemaining,
                suggestedOrderQuantity,
                status,
                message
        );
    }
}
