package com.example.stockmanager.warehouse;

import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.movement.MovementType;
import com.example.stockmanager.movement.StockMovementRepository;
import com.example.stockmanager.product.Product;
import com.example.stockmanager.stock.Stock;
import com.example.stockmanager.stock.StockRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class WarehouseIntelligenceServiceTest {

    @Mock
    private WarehouseService warehouseService;
    @Mock
    private StockRepository stockRepository;
    @Mock
    private StockMovementRepository stockMovementRepository;
    @Mock
    private CurrentUserService currentUserService;

    @InjectMocks
    private WarehouseIntelligenceService warehouseIntelligenceService;

    @Test
    void getAllMetrics_returnsZeroScoreForEmptyWarehouse() {
        when(currentUserService.isSuperAdmin()).thenReturn(false);
        when(currentUserService.requireCompanyId()).thenReturn(1L);
        when(warehouseService.findAll(1L)).thenReturn(List.of(
                new WarehouseResponse(10L, 1L, "Main", "Paris", null, null, true, null, null)));
        when(stockRepository.findAllByWarehouseIdAndCompanyId(10L, 1L)).thenReturn(List.of());

        List<WarehouseMetricsResponse> metrics = warehouseIntelligenceService.getAllMetrics(null);

        assertThat(metrics).hasSize(1);
        assertThat(metrics.get(0).performanceScore()).isEqualTo(0.0);
        assertThat(metrics.get(0).performanceLabel()).isEqualTo("EMPTY");
    }

    @Test
    void getRedistributionSuggestions_suggestsTransferBetweenWarehouses() {
        when(currentUserService.isSuperAdmin()).thenReturn(false);
        when(currentUserService.requireCompanyId()).thenReturn(1L);

        Product product = new Product();
        product.setId(5L);
        product.setName("Widget");
        product.setMinThreshold(10);

        Stock over = buildStock(product, 10L, "Over WH", 50);
        Stock under = buildStock(product, 20L, "Under WH", 2);

        when(stockRepository.findAllByCompanyId(1L)).thenReturn(List.of(over, under));

        List<RedistributionSuggestionResponse> suggestions =
                warehouseIntelligenceService.getRedistributionSuggestions(null);

        assertThat(suggestions).isNotEmpty();
        assertThat(suggestions.get(0).suggestedQuantity()).isGreaterThan(0);
    }

    @Test
    void computeMetrics_usesSourceWarehouseForOutbound() {
        when(currentUserService.isSuperAdmin()).thenReturn(false);
        when(currentUserService.requireCompanyId()).thenReturn(1L);
        when(warehouseService.findAll(1L)).thenReturn(List.of(
                new WarehouseResponse(10L, 1L, "Main", "Paris", null, null, true, null, null)));

        Product product = new Product();
        product.setId(5L);
        product.setMinThreshold(5);
        Stock stock = buildStock(product, 10L, "Main", 20);
        when(stockRepository.findAllByWarehouseIdAndCompanyId(10L, 1L)).thenReturn(List.of(stock));
        when(stockMovementRepository.sumQuantityByCompanyIdAndSourceWarehouseIdAndTypeAndCreatedAtAfter(
                eq(1L), eq(10L), eq(MovementType.OUT), any())).thenReturn(15);
        when(stockMovementRepository.sumQuantityByCompanyIdAndSourceWarehouseIdAndTypeAndCreatedAtAfter(
                eq(1L), eq(10L), eq(MovementType.TRANSFER), any())).thenReturn(5);

        List<WarehouseMetricsResponse> metrics = warehouseIntelligenceService.getAllMetrics(null);

        assertThat(metrics.get(0).turnoverRate30Days()).isEqualTo(1.0);
    }

    private Stock buildStock(Product product, Long warehouseId, String warehouseName, int quantity) {
        com.example.stockmanager.company.Company company = new com.example.stockmanager.company.Company();
        company.setId(1L);

        com.example.stockmanager.warehouse.Warehouse warehouse = new com.example.stockmanager.warehouse.Warehouse();
        warehouse.setId(warehouseId);
        warehouse.setCompany(company);
        warehouse.setName(warehouseName);

        Stock stock = new Stock();
        stock.setCompany(company);
        stock.setProduct(product);
        stock.setWarehouse(warehouse);
        stock.setQuantity(quantity);
        return stock;
    }
}
