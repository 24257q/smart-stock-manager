package com.example.stockmanager.intelligence;

import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.movement.MovementType;
import com.example.stockmanager.movement.StockMovementRepository;
import com.example.stockmanager.product.Product;
import com.example.stockmanager.product.ProductRepository;
import com.example.stockmanager.stock.Stock;
import com.example.stockmanager.stock.StockRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

@Service
public class InventoryIntelligenceService {

    private final ProductRepository productRepository;
    private final StockRepository stockRepository;
    private final StockMovementRepository stockMovementRepository;
    private final CurrentUserService currentUserService;

    public InventoryIntelligenceService(
            ProductRepository productRepository,
            StockRepository stockRepository,
            StockMovementRepository stockMovementRepository,
            CurrentUserService currentUserService) {
        this.productRepository = productRepository;
        this.stockRepository = stockRepository;
        this.stockMovementRepository = stockMovementRepository;
        this.currentUserService = currentUserService;
    }

    @Transactional(readOnly = true)
    public InventoryIntelligenceResponse analyze(Long requestedCompanyId) {
        Long companyId = resolveCompanyId(requestedCompanyId);
        LocalDateTime since30 = LocalDateTime.now().minusDays(30);
        LocalDateTime since90 = LocalDateTime.now().minusDays(90);

        List<Product> products = productRepository.findAllByCompanyId(companyId);
        List<ProductMetrics> metrics = new ArrayList<>();

        for (Product product : products) {
            int stock = stockRepository.sumQuantityByProductIdAndCompanyId(product.getId(), companyId);
            int out30 = stockMovementRepository.sumQuantityByCompanyIdAndProductIdAndTypeAndCreatedAtAfter(
                    companyId, product.getId(), MovementType.OUT, since30);
            int in30 = stockMovementRepository.sumQuantityByCompanyIdAndProductIdAndTypeAndCreatedAtAfter(
                    companyId, product.getId(), MovementType.IN, since30);
            int out90 = stockMovementRepository.sumQuantityByCompanyIdAndProductIdAndTypeAndCreatedAtAfter(
                    companyId, product.getId(), MovementType.OUT, since90);

            double dailyOut = out30 / 30.0;
            double turnover = stock > 0 ? (double) out30 / stock : 0;
            BigDecimal value = product.getPrice().multiply(BigDecimal.valueOf(stock));

            metrics.add(new ProductMetrics(product, stock, out30, in30, out90, dailyOut, turnover, value));
        }

        List<InventoryIntelligenceResponse.ProductInsight> fastMoving = topBy(metrics, ProductMetrics::out30, 10, "Fast moving");
        List<InventoryIntelligenceResponse.ProductInsight> slowMoving = metrics.stream()
                .filter(m -> m.out30() > 0 && m.out30() < 5)
                .sorted(Comparator.comparingInt(ProductMetrics::out30))
                .limit(10)
                .map(m -> toInsight(m, m.out30(), "Slow moving"))
                .toList();
        List<InventoryIntelligenceResponse.ProductInsight> deadStock = metrics.stream()
                .filter(m -> m.stock() > 0 && m.out90() == 0)
                .sorted(Comparator.comparing(ProductMetrics::value).reversed())
                .limit(10)
                .map(m -> toInsight(m, m.stock(), "No sales 90d"))
                .toList();
        List<InventoryIntelligenceResponse.ProductInsight> overstock = metrics.stream()
                .filter(m -> m.stock() > m.product().getMinThreshold() * 2 && m.out30() < m.stock() / 30.0)
                .sorted(Comparator.comparing(ProductMetrics::value).reversed())
                .limit(10)
                .map(m -> toInsight(m, m.stock(), "Overstock"))
                .toList();
        List<InventoryIntelligenceResponse.ProductInsight> understock = metrics.stream()
                .filter(m -> m.stock() > 0 && m.stock() <= m.product().getMinThreshold())
                .sorted(Comparator.comparingInt(ProductMetrics::stock))
                .limit(10)
                .map(m -> toInsight(m, m.stock(), "Understock"))
                .toList();
        List<InventoryIntelligenceResponse.ProductInsight> stockoutRisk = metrics.stream()
                .filter(m -> m.dailyOut() > 0 && m.stock() / m.dailyOut() <= 15)
                .sorted(Comparator.comparingDouble(m -> m.stock() / Math.max(m.dailyOut(), 0.01)))
                .limit(10)
                .map(m -> toInsight(m, m.stock() / Math.max(m.dailyOut(), 0.01), "Days left"))
                .toList();
        List<InventoryIntelligenceResponse.ProductInsight> topConsumed = topBy(metrics, ProductMetrics::out30, 10, "Units OUT 30d");
        List<InventoryIntelligenceResponse.ProductInsight> topPurchased = topBy(metrics, ProductMetrics::in30, 10, "Units IN 30d");
        List<InventoryIntelligenceResponse.ProductInsight> frequentlyReordered = metrics.stream()
                .filter(m -> m.in30() >= 10)
                .sorted(Comparator.comparingInt(ProductMetrics::in30).reversed())
                .limit(10)
                .map(m -> toInsight(m, m.in30(), "Reorder freq"))
                .toList();

        BigDecimal inventoryValue = metrics.stream()
                .map(ProductMetrics::value)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        BigDecimal overstockValue = overstock.stream()
                .map(i -> findValue(metrics, i.productId()))
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        BigDecimal deadValue = deadStock.stream()
                .map(i -> findValue(metrics, i.productId()))
                .reduce(BigDecimal.ZERO, BigDecimal::add);

        double totalOut30 = metrics.stream().mapToInt(ProductMetrics::out30).sum();
        double totalStock = metrics.stream().mapToInt(ProductMetrics::stock).sum();
        double turnover = totalStock > 0 ? totalOut30 / totalStock : 0;
        double avgDailyDemand = totalOut30 / 30.0;
        String demandTrend = computeDemandTrend(metrics);

        double health = computeHealthScore(metrics, understock.size(), overstock.size(), deadStock.size());

        return new InventoryIntelligenceResponse(
                round1(health),
                inventoryValue.setScale(2, RoundingMode.HALF_UP),
                overstockValue.setScale(2, RoundingMode.HALF_UP),
                deadValue.setScale(2, RoundingMode.HALF_UP),
                round2(turnover),
                round2(avgDailyDemand),
                demandTrend,
                fastMoving,
                slowMoving,
                deadStock,
                overstock,
                understock,
                stockoutRisk,
                topConsumed,
                topPurchased,
                frequentlyReordered,
                buildAbc(metrics));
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

    private List<InventoryIntelligenceResponse.AbcItem> buildAbc(List<ProductMetrics> metrics) {
        int totalOut = metrics.stream().mapToInt(ProductMetrics::out30).sum();
        if (totalOut == 0) {
            return List.of();
        }
        List<ProductMetrics> sorted = metrics.stream()
                .filter(m -> m.out30() > 0)
                .sorted(Comparator.comparingInt(ProductMetrics::out30).reversed())
                .toList();

        double cumulative = 0;
        List<InventoryIntelligenceResponse.AbcItem> abc = new ArrayList<>();
        for (ProductMetrics m : sorted) {
            double share = (double) m.out30() / totalOut;
            cumulative += share;
            char segment = cumulative <= 0.8 ? 'A' : cumulative <= 0.95 ? 'B' : 'C';
            abc.add(new InventoryIntelligenceResponse.AbcItem(
                    m.product().getId(),
                    m.product().getName(),
                    segment,
                    round2(share),
                    round2(cumulative)));
        }
        return abc;
    }

    private double computeHealthScore(
            List<ProductMetrics> metrics, int understock, int overstock, int dead) {
        if (metrics.isEmpty()) {
            return 0;
        }
        double base = 100;
        base -= understock * 3.0;
        base -= overstock * 2.0;
        base -= dead * 4.0;
        return Math.max(0, Math.min(100, base));
    }

    private String computeDemandTrend(List<ProductMetrics> metrics) {
        double recent = metrics.stream().mapToInt(ProductMetrics::out30).sum();
        double prior = metrics.stream().mapToInt(ProductMetrics::out90).sum() - recent;
        if (prior <= 0 && recent > 0) {
            return "INCREASING";
        }
        if (prior <= 0) {
            return "STABLE";
        }
        double ratio = (recent - prior) / prior;
        if (ratio > 0.15) {
            return "INCREASING";
        }
        if (ratio < -0.15) {
            return "DECREASING";
        }
        return "STABLE";
    }

    private List<InventoryIntelligenceResponse.ProductInsight> topBy(
            List<ProductMetrics> metrics,
            java.util.function.ToIntFunction<ProductMetrics> key,
            int limit,
            String label) {
        return metrics.stream()
                .sorted(Comparator.comparingInt(key).reversed())
                .limit(limit)
                .filter(m -> key.applyAsInt(m) > 0)
                .map(m -> toInsight(m, key.applyAsInt(m), label))
                .toList();
    }

    private InventoryIntelligenceResponse.ProductInsight toInsight(ProductMetrics m, double metric, String label) {
        return new InventoryIntelligenceResponse.ProductInsight(
                m.product().getId(),
                m.product().getName(),
                m.stock(),
                metric,
                label);
    }

    private BigDecimal findValue(List<ProductMetrics> metrics, Long productId) {
        return metrics.stream()
                .filter(m -> m.product().getId().equals(productId))
                .map(ProductMetrics::value)
                .findFirst()
                .orElse(BigDecimal.ZERO);
    }

    private double round1(double v) {
        return Math.round(v * 10.0) / 10.0;
    }

    private double round2(double v) {
        return Math.round(v * 100.0) / 100.0;
    }

    private record ProductMetrics(
            Product product,
            int stock,
            int out30,
            int in30,
            int out90,
            double dailyOut,
            double turnover,
            BigDecimal value
    ) {
    }
}
