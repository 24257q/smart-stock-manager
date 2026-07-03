package com.example.stockmanager.stock;

import com.example.stockmanager.alert.AlertService;
import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.common.ForbiddenException;
import com.example.stockmanager.company.Company;
import com.example.stockmanager.company.CompanyService;
import com.example.stockmanager.movement.MovementType;
import com.example.stockmanager.movement.StockMovement;
import com.example.stockmanager.movement.StockMovementRepository;
import com.example.stockmanager.movement.StockMovementResponse;
import com.example.stockmanager.product.Product;
import com.example.stockmanager.product.ProductService;
import com.example.stockmanager.user.Role;
import com.example.stockmanager.user.User;
import com.example.stockmanager.warehouse.Warehouse;
import com.example.stockmanager.warehouse.WarehouseService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class StockServiceTest {

    @Mock
    private StockRepository stockRepository;
    @Mock
    private StockMovementRepository stockMovementRepository;
    @Mock
    private ProductService productService;
    @Mock
    private WarehouseService warehouseService;
    @Mock
    private CompanyService companyService;
    @Mock
    private CurrentUserService currentUserService;
    @Mock
    private AlertService alertService;

    @InjectMocks
    private StockService stockService;

    private Company company;
    private Product product;
    private Warehouse warehouse;
    private User user;

    @BeforeEach
    void setUp() {
        lenient().doNothing().when(currentUserService).assertCanModify();
        lenient().when(currentUserService.isSuperAdmin()).thenReturn(false);
        lenient().doAnswer(invocation -> true).when(currentUserService).hasAnyRole(any(Role[].class));

        company = new Company();
        company.setId(1L);
        company.setName("Test Co");

        lenient().when(companyService.getCompanyOrThrow(1L)).thenReturn(company);

        product = new Product();
        product.setId(10L);
        product.setCompany(company);
        product.setName("Cable USB-C");
        product.setReference("USB-C-001");
        product.setMinThreshold(10);

        warehouse = new Warehouse();
        warehouse.setId(20L);
        warehouse.setCompany(company);
        warehouse.setName("Main Warehouse");

        user = new User();
        user.setId(5L);
        user.setFirstName("Jean");
        user.setLastName("Dupont");
        user.setRole(Role.STOCK_MANAGER);
        user.setCompany(company);
    }

    @Test
    void increaseStock_createsStockWhenAbsent() {
        when(currentUserService.requireCompanyId()).thenReturn(1L);
        when(productService.getAccessibleProduct(10L)).thenReturn(product);
        when(warehouseService.getAccessibleWarehouse(20L)).thenReturn(warehouse);
        when(stockRepository.findByProductIdAndWarehouseIdAndCompanyIdForUpdate(10L, 20L, 1L))
                .thenReturn(Optional.empty());
        when(companyService.getCompanyOrThrow(1L)).thenReturn(company);
        when(stockRepository.save(any(Stock.class))).thenAnswer(invocation -> {
            Stock stock = invocation.getArgument(0);
            stock.setId(100L);
            return stock;
        });
        when(currentUserService.getCurrentUser()).thenReturn(user);
        when(stockMovementRepository.save(any(StockMovement.class))).thenAnswer(invocation -> {
            StockMovement movement = invocation.getArgument(0);
            movement.setId(200L);
            return movement;
        });

        StockMovementResponse response = stockService.increaseStock(10L, 20L, 50, "Initial stock");

        assertThat(response.type()).isEqualTo(MovementType.IN);
        assertThat(response.newQuantity()).isEqualTo(50);
        verify(alertService).checkAndCreateLowStockAlert(10L, 20L);
    }

    @Test
    void decreaseStock_reducesQuantity() {
        Stock existing = buildStock(30);
        when(currentUserService.requireCompanyId()).thenReturn(1L);
        when(productService.getAccessibleProduct(10L)).thenReturn(product);
        when(warehouseService.getAccessibleWarehouse(20L)).thenReturn(warehouse);
        when(stockRepository.findByProductIdAndWarehouseIdAndCompanyIdForUpdate(10L, 20L, 1L))
                .thenReturn(Optional.of(existing));
        when(currentUserService.getCurrentUser()).thenReturn(user);
        when(stockMovementRepository.save(any(StockMovement.class))).thenAnswer(invocation -> {
            StockMovement movement = invocation.getArgument(0);
            movement.setId(201L);
            return movement;
        });

        StockMovementResponse response = stockService.decreaseStock(10L, 20L, 10, "Sale");

        assertThat(response.type()).isEqualTo(MovementType.OUT);
        assertThat(response.newQuantity()).isEqualTo(20);
        assertThat(existing.getQuantity()).isEqualTo(20);
    }

    @Test
    void decreaseStock_rejectsInsufficientStock() {
        Stock existing = buildStock(5);
        when(currentUserService.requireCompanyId()).thenReturn(1L);
        when(productService.getAccessibleProduct(10L)).thenReturn(product);
        when(warehouseService.getAccessibleWarehouse(20L)).thenReturn(warehouse);
        when(stockRepository.findByProductIdAndWarehouseIdAndCompanyIdForUpdate(10L, 20L, 1L))
                .thenReturn(Optional.of(existing));

        assertThatThrownBy(() -> stockService.decreaseStock(10L, 20L, 10, "Sale"))
                .isInstanceOf(BadRequestException.class)
                .hasMessageContaining("Insufficient stock");
    }

    @Test
    void transferStock_updatesSourceAndDestination() {
        Warehouse destination = new Warehouse();
        destination.setId(21L);
        destination.setCompany(company);
        destination.setName("Secondary");

        Stock sourceStock = buildStock(20);
        Stock destinationStock = buildStock(5);
        destinationStock.setWarehouse(destination);

        when(currentUserService.requireCompanyId()).thenReturn(1L);
        when(productService.getAccessibleProduct(10L)).thenReturn(product);
        when(warehouseService.getAccessibleWarehouse(20L)).thenReturn(warehouse);
        when(warehouseService.getAccessibleWarehouse(21L)).thenReturn(destination);
        when(stockRepository.findByProductIdAndWarehouseIdAndCompanyIdForUpdate(10L, 20L, 1L))
                .thenReturn(Optional.of(sourceStock));
        when(stockRepository.findByProductIdAndWarehouseIdAndCompanyIdForUpdate(10L, 21L, 1L))
                .thenReturn(Optional.of(destinationStock));
        when(currentUserService.getCurrentUser()).thenReturn(user);
        when(stockMovementRepository.save(any(StockMovement.class))).thenAnswer(invocation -> {
            StockMovement movement = invocation.getArgument(0);
            movement.setId(202L);
            return movement;
        });

        StockMovementResponse response = stockService.transferStock(10L, 20L, 21L, 5, "Transfer");

        assertThat(response.type()).isEqualTo(MovementType.TRANSFER);
        assertThat(sourceStock.getQuantity()).isEqualTo(15);
        assertThat(destinationStock.getQuantity()).isEqualTo(10);
        verify(alertService).checkAndCreateLowStockAlert(10L, 20L);
        verify(alertService).checkAndCreateLowStockAlert(10L, 21L);
    }

    @Test
    void adjustStock_replacesQuantity() {
        Stock existing = buildStock(40);
        when(currentUserService.requireCompanyId()).thenReturn(1L);
        when(productService.getAccessibleProduct(10L)).thenReturn(product);
        when(warehouseService.getAccessibleWarehouse(20L)).thenReturn(warehouse);
        when(stockRepository.findByProductIdAndWarehouseIdAndCompanyIdForUpdate(10L, 20L, 1L))
                .thenReturn(Optional.of(existing));
        when(currentUserService.getCurrentUser()).thenReturn(user);
        when(stockMovementRepository.save(any(StockMovement.class))).thenAnswer(invocation -> {
            StockMovement movement = invocation.getArgument(0);
            movement.setId(203L);
            return movement;
        });

        StockMovementResponse response = stockService.adjustStock(10L, 20L, 100, "Inventory correction");

        assertThat(response.type()).isEqualTo(MovementType.ADJUSTMENT);
        assertThat(response.newQuantity()).isEqualTo(100);
        assertThat(existing.getQuantity()).isEqualTo(100);
    }

    @Test
    void auditorCannotPerformMovement() {
        reset(currentUserService);
        doThrow(new ForbiddenException("Auditors have read-only access"))
                .when(currentUserService).assertCanModify();

        assertThatThrownBy(() -> stockService.increaseStock(10L, 20L, 5, "test"))
                .isInstanceOf(ForbiddenException.class);
    }

    private Stock buildStock(int quantity) {
        Stock stock = new Stock();
        stock.setId(100L);
        stock.setCompany(company);
        stock.setProduct(product);
        stock.setWarehouse(warehouse);
        stock.setQuantity(quantity);
        return stock;
    }
}
