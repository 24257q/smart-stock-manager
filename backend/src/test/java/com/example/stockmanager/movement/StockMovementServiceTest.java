package com.example.stockmanager.movement;

import com.example.stockmanager.common.CurrentUserService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.jpa.domain.Specification;

import java.time.LocalDateTime;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class StockMovementServiceTest {

    @Mock
    private com.example.stockmanager.stock.StockService stockService;
    @Mock
    private StockMovementRepository stockMovementRepository;
    @Mock
    private CurrentUserService currentUserService;

    @InjectMocks
    private StockMovementService stockMovementService;

    @Test
    void getHistory_filtersByType() {
        when(currentUserService.isSuperAdmin()).thenReturn(false);
        when(currentUserService.requireCompanyId()).thenReturn(1L);

        StockMovement movement = buildMovement();
        when(stockMovementRepository.findAll(any(Specification.class))).thenReturn(List.of(movement));

        List<StockMovementResponse> history = stockMovementService.getHistory(
                null, null, null, MovementType.OUT, null, null, null);

        assertThat(history).hasSize(1);
        assertThat(history.getFirst().type()).isEqualTo(MovementType.OUT);
    }

    private StockMovement buildMovement() {
        com.example.stockmanager.company.Company company = new com.example.stockmanager.company.Company();
        company.setId(1L);

        com.example.stockmanager.product.Product product = new com.example.stockmanager.product.Product();
        product.setId(10L);
        product.setCompany(company);
        product.setName("Cable USB-C");
        product.setReference("USB-C-001");

        com.example.stockmanager.user.User user = new com.example.stockmanager.user.User();
        user.setId(5L);
        user.setFirstName("Jean");
        user.setLastName("Dupont");

        StockMovement movement = new StockMovement();
        movement.setId(1L);
        movement.setCompany(company);
        movement.setProduct(product);
        movement.setUser(user);
        movement.setType(MovementType.OUT);
        movement.setQuantity(10);
        movement.setPreviousQuantity(30);
        movement.setNewQuantity(20);
        return movement;
    }
}
