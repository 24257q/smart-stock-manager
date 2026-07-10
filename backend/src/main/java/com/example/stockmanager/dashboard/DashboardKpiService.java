package com.example.stockmanager.dashboard;

import com.example.stockmanager.alert.AlertRepository;
import com.example.stockmanager.category.CategoryRepository;
import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.forecast.ForecastModelType;
import com.example.stockmanager.forecast.ForecastService;
import com.example.stockmanager.forecast.ForecastStatus;
import com.example.stockmanager.inbox.InboxService;
import com.example.stockmanager.intelligence.InventoryIntelligenceService;
import com.example.stockmanager.intelligence.InventoryIntelligenceResponse;
import com.example.stockmanager.movement.MovementType;
import com.example.stockmanager.movement.StockMovementRepository;
import com.example.stockmanager.product.Product;
import com.example.stockmanager.product.ProductRepository;
import com.example.stockmanager.stock.StockRepository;
import com.example.stockmanager.warehouse.WarehouseRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

@Service
public class DashboardKpiService {

    private final ProductRepository productRepository;
    private final StockRepository stockRepository;
    private final WarehouseRepository warehouseRepository;
    private final CategoryRepository categoryRepository;
    private final InboxService inboxService;
    private final InventoryIntelligenceService inventoryIntelligenceService;
    private final StockMovementRepository stockMovementRepository;
    private final ForecastService forecastService;
    private final CurrentUserService currentUserService;

    public DashboardKpiService(
            ProductRepository productRepository,
            StockRepository stockRepository,
            WarehouseRepository warehouseRepository,
            CategoryRepository categoryRepository,
            InboxService inboxService,
            InventoryIntelligenceService inventoryIntelligenceService,
            StockMovementRepository stockMovementRepository,
            ForecastService forecastService,
            CurrentUserService currentUserService) {
        this.productRepository = productRepository;
        this.stockRepository = stockRepository;
        this.warehouseRepository = warehouseRepository;
        this.categoryRepository = categoryRepository;
        this.inboxService = inboxService;
        this.inventoryIntelligenceService = inventoryIntelligenceService;
        this.stockMovementRepository = stockMovementRepository;
        this.forecastService = forecastService;
        this.currentUserService = currentUserService;
    }

    @Transactional(readOnly = true)
    public DashboardKpiResponse getKpis(Long requestedCompanyId) {
        currentUserService.assertNotStockTransporter();
        Long companyId = resolveCompanyId(requestedCompanyId);
        InventoryIntelligenceResponse intel = inventoryIntelligenceService.analyze(companyId);

        int products = productRepository.findAllByCompanyId(companyId).size();
        int lowStock = stockRepository.findLowStockByCompanyId(companyId).size();
        int outOfStock = (int) stockRepository.countOutOfStockByCompanyId(companyId);
        int unread = inboxService.findUnread(companyId, null).stream()
                .filter(i -> !i.read())
                .toList()
                .size();
        int warehouses = warehouseRepository.findAllByCompanyId(companyId).size();
        int categories = categoryRepository.findAllByCompanyId(companyId).size();

        int predictedStockouts = intel.stockoutRiskProducts().size();
        int toReorder = intel.understockProducts().size() + intel.stockoutRiskProducts().size();

        double forecastAccuracy = estimateForecastAccuracy(companyId);
        double fillRate = estimateFillRate(companyId);
        double serviceLevel = Math.max(0, 100 - (lowStock * 100.0 / Math.max(products, 1)));

        return new DashboardKpiResponse(
                products,
                lowStock,
                outOfStock,
                unread,
                warehouses,
                categories,
                intel.inventoryValue(),
                intel.inventoryHealthScore(),
                forecastAccuracy,
                predictedStockouts,
                toReorder,
                intel.overstockValue(),
                intel.deadStockValue(),
                intel.inventoryTurnover(),
                intel.averageDailyDemand(),
                fillRate,
                serviceLevel,
                intel.demandTrend(),
                buildDemandSeries(companyId));
    }

    private List<DashboardKpiResponse.TrendPoint> buildDemandSeries(Long companyId) {
        List<DashboardKpiResponse.TrendPoint> points = new ArrayList<>();
        LocalDate today = LocalDate.now();
        for (int i = 13; i >= 0; i--) {
            LocalDate day = today.minusDays(i);
            LocalDateTime from = day.atStartOfDay();
            LocalDateTime to = day.plusDays(1).atStartOfDay();
            int qty = stockMovementRepository.findAllByCompanyIdOrderByCreatedAtDesc(companyId).stream()
                    .filter(m -> m.getType() == MovementType.OUT)
                    .filter(m -> !m.getCreatedAt().isBefore(from) && m.getCreatedAt().isBefore(to))
                    .mapToInt(m -> m.getQuantity())
                    .sum();
            points.add(new DashboardKpiResponse.TrendPoint(day.toString(), qty));
        }
        return points;
    }

    private double estimateForecastAccuracy(Long companyId) {
        List<Product> products = productRepository.findAllByCompanyId(companyId);
        if (products.isEmpty()) {
            return 0;
        }
        double sum = 0;
        int count = 0;
        for (Product product : products) {
            try {
                var forecast = forecastService.getProductForecast(product.getId());
                if (forecast.forecastModelType() == ForecastModelType.ML_PREDICTION) {
                    sum += forecast.confidenceScore();
                    count++;
                } else if (forecast.status() != ForecastStatus.INSUFFICIENT_DATA) {
                    sum += 0.55;
                    count++;
                }
            } catch (Exception ignored) {
                // skip inaccessible products
            }
        }
        return count == 0 ? 0 : Math.round((sum / count) * 100.0) / 100.0;
    }

    private double estimateFillRate(Long companyId) {
        LocalDateTime since = LocalDateTime.now().minusDays(30);
        int outQty = productRepository.findAllByCompanyId(companyId).stream()
                .mapToInt(p -> stockMovementRepository.sumQuantityByCompanyIdAndProductIdAndTypeAndCreatedAtAfter(
                        companyId, p.getId(), MovementType.OUT, since))
                .sum();
        int inQty = productRepository.findAllByCompanyId(companyId).stream()
                .mapToInt(p -> stockMovementRepository.sumQuantityByCompanyIdAndProductIdAndTypeAndCreatedAtAfter(
                        companyId, p.getId(), MovementType.IN, since))
                .sum();
        if (outQty == 0) {
            return 100;
        }
        return Math.min(100, Math.round((double) inQty / outQty * 1000.0) / 10.0);
    }

    private Long resolveCompanyId(Long requestedCompanyId) {
        if (currentUserService.isSuperAdmin()) {
            if (requestedCompanyId == null) {
                throw new BadRequestException("companyId query parameter is required for super admin");
            }
            return requestedCompanyId;
        }
        return currentUserService.requireCompanyId();
    }
}
