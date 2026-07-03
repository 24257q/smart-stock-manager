package com.example.stockmanager.alert;

import com.example.stockmanager.company.Company;
import com.example.stockmanager.product.Product;
import com.example.stockmanager.stock.Stock;
import com.example.stockmanager.stock.StockRepository;
import com.example.stockmanager.warehouse.Warehouse;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Optional;

import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AlertServiceTest {

    @Mock
    private AlertRepository alertRepository;
    @Mock
    private StockRepository stockRepository;

    @InjectMocks
    private AlertService alertService;

    @Test
    void checkAndCreateLowStockAlert_createsAlertWhenBelowThreshold() {
        Stock stock = buildStock(8, 10);
        when(stockRepository.findByProductIdAndWarehouseId(10L, 20L)).thenReturn(Optional.of(stock));
        when(alertRepository.existsByProductIdAndWarehouseIdAndReadFalseAndCompanyId(10L, 20L, 1L))
                .thenReturn(false);

        alertService.checkAndCreateLowStockAlert(10L, 20L);

        verify(alertRepository).save(any(Alert.class));
    }

    @Test
    void checkAndCreateLowStockAlert_doesNotDuplicateUnreadAlert() {
        Stock stock = buildStock(5, 10);
        when(stockRepository.findByProductIdAndWarehouseId(10L, 20L)).thenReturn(Optional.of(stock));
        when(alertRepository.existsByProductIdAndWarehouseIdAndReadFalseAndCompanyId(10L, 20L, 1L))
                .thenReturn(true);

        alertService.checkAndCreateLowStockAlert(10L, 20L);

        verify(alertRepository, never()).save(any(Alert.class));
    }

    private Stock buildStock(int quantity, int minThreshold) {
        Company company = new Company();
        company.setId(1L);

        Product product = new Product();
        product.setId(10L);
        product.setCompany(company);
        product.setName("Cable USB-C");
        product.setMinThreshold(minThreshold);

        Warehouse warehouse = new Warehouse();
        warehouse.setId(20L);
        warehouse.setCompany(company);
        warehouse.setName("Main Warehouse");

        Stock stock = new Stock();
        stock.setCompany(company);
        stock.setProduct(product);
        stock.setWarehouse(warehouse);
        stock.setQuantity(quantity);
        return stock;
    }
}
