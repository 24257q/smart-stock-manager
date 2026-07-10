package com.example.stockmanager.alert;

import com.example.stockmanager.common.CurrentUserService;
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
import com.example.stockmanager.event.AfterCommitEventPublisher;
import com.example.stockmanager.email.EmailDedupService;
import com.example.stockmanager.notification.NotificationService;
import com.example.stockmanager.user.User;

import java.util.Optional;

import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AlertServiceTest {

    @Mock
    private AlertRepository alertRepository;
    @Mock
    private StockRepository stockRepository;
    @Mock
    private CurrentUserService currentUserService;
    @Mock
    private AfterCommitEventPublisher eventPublisher;
    @Mock
    private NotificationService notificationService;
    @Mock
    private EmailDedupService emailDedupService;

    @InjectMocks
    private AlertService alertService;

    @Test
    void checkAndCreateLowStockAlert_createsAlertWhenBelowThreshold() {
        Stock stock = buildStock(8, 10);
        when(stockRepository.findByProductIdAndWarehouseId(10L, 20L)).thenReturn(Optional.of(stock));
        when(alertRepository.existsByProductIdAndWarehouseIdAndReadFalseAndDismissedFalseAndCompanyId(10L, 20L, 1L))
                .thenReturn(false);
        when(alertRepository.save(any(Alert.class))).thenAnswer(invocation -> {
            Alert alert = invocation.getArgument(0);
            alert.setId(99L);
            return alert;
        });
        User actor = new User();
        actor.setId(1L);
        actor.setEmail("admin@test.com");
        when(currentUserService.getCurrentUser()).thenReturn(actor);

        alertService.checkAndCreateLowStockAlert(10L, 20L);

        verify(alertRepository).save(any(Alert.class));
        verify(eventPublisher).publish(any());
    }

    @Test
    void checkAndCreateLowStockAlert_doesNotDuplicateUnreadAlert() {
        Stock stock = buildStock(5, 10);
        when(stockRepository.findByProductIdAndWarehouseId(10L, 20L)).thenReturn(Optional.of(stock));
        when(alertRepository.existsByProductIdAndWarehouseIdAndReadFalseAndDismissedFalseAndCompanyId(10L, 20L, 1L))
                .thenReturn(true);

        alertService.checkAndCreateLowStockAlert(10L, 20L);

        verify(alertRepository, never()).save(any(Alert.class));
        verify(eventPublisher, never()).publish(any());
    }

    @Test
    void checkAndCreateLowStockAlert_upgradesToOutOfStock() {
        Stock stock = buildStock(0, 10);
        when(stockRepository.findByProductIdAndWarehouseId(10L, 20L)).thenReturn(Optional.of(stock));
        Alert existing = new Alert();
        existing.setId(50L);
        existing.setType(AlertType.LOW_STOCK);
        existing.setCompany(stock.getCompany());
        existing.setProduct(stock.getProduct());
        existing.setWarehouse(stock.getWarehouse());
        when(alertRepository.findByProductIdAndWarehouseIdAndReadFalseAndDismissedFalseAndCompanyId(10L, 20L, 1L))
                .thenReturn(Optional.of(existing));
        when(alertRepository.save(any(Alert.class))).thenAnswer(invocation -> invocation.getArgument(0));
        User actor = new User();
        actor.setId(1L);
        actor.setEmail("admin@test.com");
        when(currentUserService.getCurrentUser()).thenReturn(actor);

        alertService.checkAndCreateLowStockAlert(10L, 20L);

        verify(alertRepository).save(argThat(alert -> alert.getType() == AlertType.OUT_OF_STOCK));
        verify(eventPublisher).publish(any());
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
