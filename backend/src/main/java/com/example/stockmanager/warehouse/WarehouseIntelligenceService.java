package com.example.stockmanager.warehouse;

import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.movement.MovementType;
import com.example.stockmanager.movement.StockMovementRepository;
import com.example.stockmanager.product.Product;
import com.example.stockmanager.stock.Stock;
import com.example.stockmanager.stock.StockRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

@Service
public class WarehouseIntelligenceService {

    private static final double OVERSTOCK_MULTIPLIER = 2.0;

    private final WarehouseService warehouseService;
    private final StockRepository stockRepository;
    private final StockMovementRepository stockMovementRepository;
    private final CurrentUserService currentUserService;

    public WarehouseIntelligenceService(
            WarehouseService warehouseService,
            StockRepository stockRepository,
            StockMovementRepository stockMovementRepository,
            CurrentUserService currentUserService) {
        this.warehouseService = warehouseService;
        this.stockRepository = stockRepository;
        this.stockMovementRepository = stockMovementRepository;
        this.currentUserService = currentUserService;
    }

    @Transactional(readOnly = true)
    public List<WarehouseMetricsResponse> getAllMetrics(Long requestedCompanyId) {
        Long companyId = resolveReadCompanyId(requestedCompanyId);
        return warehouseService.findAll(companyId).stream()
                .map(w -> computeMetrics(w.id(), w.name(), w.location(), companyId))
                .sorted(Comparator.comparingDouble(WarehouseMetricsResponse::performanceScore).reversed())
                .toList();
    }

    @Transactional(readOnly = true)
    public WarehouseMetricsResponse getMetrics(Long warehouseId) {
        WarehouseResponse warehouse = warehouseService.findById(warehouseId);
        Long companyId = warehouse.companyId();
        return computeMetrics(warehouse.id(), warehouse.name(), warehouse.location(), companyId);
    }

    @Transactional(readOnly = true)
    public List<RedistributionSuggestionResponse> getRedistributionSuggestions(Long requestedCompanyId) {
        Long companyId = resolveReadCompanyId(requestedCompanyId);
        List<Stock> allStocks = stockRepository.findAllByCompanyId(companyId);

        Map<Long, List<Stock>> byProduct = allStocks.stream()
                .collect(Collectors.groupingBy(s -> s.getProduct().getId()));

        List<RedistributionSuggestionResponse> suggestions = new ArrayList<>();

        for (Map.Entry<Long, List<Stock>> entry : byProduct.entrySet()) {
            List<Stock> stocks = entry.getValue();
            if (stocks.size() < 2) {
                continue;
            }

            Product product = stocks.get(0).getProduct();
            int threshold = product.getMinThreshold();

            List<Stock> overstocked = stocks.stream()
                    .filter(s -> s.getQuantity() > threshold * OVERSTOCK_MULTIPLIER)
                    .sorted(Comparator.comparingInt(Stock::getQuantity).reversed())
                    .toList();

            List<Stock> understocked = stocks.stream()
                    .filter(s -> s.getQuantity() < threshold)
                    .sorted(Comparator.comparingInt(Stock::getQuantity))
                    .toList();

            for (Stock under : understocked) {
                int deficit = threshold - under.getQuantity();
                if (deficit <= 0) {
                    continue;
                }

                for (Stock over : overstocked) {
                    if (over.getWarehouse().getId().equals(under.getWarehouse().getId())) {
                        continue;
                    }

                    int excess = over.getQuantity() - (int) (threshold * OVERSTOCK_MULTIPLIER);
                    if (excess <= 0) {
                        continue;
                    }

                    int transferQty = Math.min(deficit, excess);
                    if (transferQty <= 0) {
                        continue;
                    }

                    suggestions.add(new RedistributionSuggestionResponse(
                            product.getId(),
                            product.getName(),
                            over.getWarehouse().getId(),
                            over.getWarehouse().getName(),
                            over.getQuantity(),
                            under.getWarehouse().getId(),
                            under.getWarehouse().getName(),
                            under.getQuantity(),
                            transferQty,
                            threshold,
                            String.format(
                                    "Transfer %d units from %s (overstock) to %s (understock)",
                                    transferQty,
                                    over.getWarehouse().getName(),
                                    under.getWarehouse().getName())
                    ));
                    break;
                }
            }
        }

        return suggestions.stream()
                .sorted(Comparator.comparingInt(RedistributionSuggestionResponse::suggestedQuantity).reversed())
                .limit(50)
                .toList();
    }

    private WarehouseMetricsResponse computeMetrics(
            Long warehouseId, String name, String location, Long companyId) {
        List<Stock> stocks = stockRepository.findAllByWarehouseIdAndCompanyId(warehouseId, companyId);

        int totalUnits = 0;
        BigDecimal totalValue = BigDecimal.ZERO;
        int lowStock = 0;
        int understock = 0;
        int overstock = 0;
        int outOfStock = 0;
        int healthy = 0;
        double scoreSum = 0;

        for (Stock stock : stocks) {
            int qty = stock.getQuantity();
            int threshold = stock.getProduct().getMinThreshold();
            totalUnits += qty;

            if (stock.getProduct().getPrice() != null) {
                totalValue = totalValue.add(
                        stock.getProduct().getPrice().multiply(BigDecimal.valueOf(qty)));
            }

            if (qty == 0) {
                outOfStock++;
                scoreSum += 0;
            } else if (qty < threshold) {
                understock++;
                lowStock++;
                scoreSum += 40;
            } else if (qty > threshold * OVERSTOCK_MULTIPLIER) {
                overstock++;
                scoreSum += 70;
            } else {
                healthy++;
                scoreSum += 100;
            }
        }

        int totalProducts = stocks.size();
        double performanceScore = totalProducts == 0
                ? 0.0
                : scoreSum / totalProducts;

        LocalDateTime since = LocalDateTime.now().minusDays(30);
        int outbound = sumOutboundMovements(companyId, warehouseId, since);
        double turnoverRate = totalUnits == 0 ? 0.0 : (double) outbound / totalUnits;

        String label = performanceScore >= 80 ? "EXCELLENT"
                : performanceScore >= 60 ? "GOOD"
                : performanceScore >= 40 ? "FAIR"
                : totalProducts == 0 ? "EMPTY"
                : "NEEDS_ATTENTION";

        return new WarehouseMetricsResponse(
                warehouseId,
                name,
                location,
                totalProducts,
                totalUnits,
                totalValue,
                lowStock,
                understock,
                overstock,
                outOfStock,
                healthy,
                Math.round(performanceScore * 10.0) / 10.0,
                Math.round(turnoverRate * 100.0) / 100.0,
                label
        );
    }

    private int sumOutboundMovements(Long companyId, Long warehouseId, LocalDateTime since) {
        int outQty = stockMovementRepository.sumQuantityByCompanyIdAndSourceWarehouseIdAndTypeAndCreatedAtAfter(
                companyId, warehouseId, MovementType.OUT, since);
        int transferQty = stockMovementRepository.sumQuantityByCompanyIdAndSourceWarehouseIdAndTypeAndCreatedAtAfter(
                companyId, warehouseId, MovementType.TRANSFER, since);
        return outQty + transferQty;
    }

    private Long resolveReadCompanyId(Long requestedCompanyId) {
        if (currentUserService.isSuperAdmin()) {
            if (requestedCompanyId == null) {
                throw new BadRequestException("companyId query parameter is required for super admin");
            }
            return requestedCompanyId;
        }
        return currentUserService.requireCompanyId();
    }
}
