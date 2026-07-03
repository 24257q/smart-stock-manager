package com.example.stockmanager.forecast;

import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.company.Company;
import com.example.stockmanager.movement.MovementType;
import com.example.stockmanager.movement.StockMovementRepository;
import com.example.stockmanager.product.Product;
import com.example.stockmanager.product.ProductService;
import com.example.stockmanager.stock.StockRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class ForecastServiceTest {

    @Mock
    private ProductService productService;
    @Mock
    private StockRepository stockRepository;
    @Mock
    private StockMovementRepository stockMovementRepository;
    @Mock
    private CurrentUserService currentUserService;

    @InjectMocks
    private ForecastService forecastService;

    @Test
    void getProductForecast_returnsInsufficientDataWhenNoOutboundMovements() {
        Company company = new Company();
        company.setId(1L);

        Product product = new Product();
        product.setId(10L);
        product.setCompany(company);
        product.setName("Cable USB-C");

        when(productService.getAccessibleProduct(10L)).thenReturn(product);
        when(stockRepository.sumQuantityByProductIdAndCompanyId(10L, 1L)).thenReturn(50);
        when(stockMovementRepository.sumQuantityByCompanyIdAndProductIdAndTypeAndCreatedAtAfter(
                eq(1L), eq(10L), eq(MovementType.OUT), any())).thenReturn(0);

        ForecastResponse response = forecastService.getProductForecast(10L);

        assertThat(response.status()).isEqualTo(ForecastStatus.INSUFFICIENT_DATA);
        assertThat(response.estimatedDaysRemaining()).isNull();
    }
}
