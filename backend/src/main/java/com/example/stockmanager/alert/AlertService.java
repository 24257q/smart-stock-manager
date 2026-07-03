package com.example.stockmanager.alert;

import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.common.NotFoundException;
import com.example.stockmanager.product.Product;
import com.example.stockmanager.stock.Stock;
import com.example.stockmanager.stock.StockRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class AlertService {

    private final AlertRepository alertRepository;
    private final StockRepository stockRepository;
    private final CurrentUserService currentUserService;

    public AlertService(
            AlertRepository alertRepository,
            StockRepository stockRepository,
            CurrentUserService currentUserService) {
        this.alertRepository = alertRepository;
        this.stockRepository = stockRepository;
        this.currentUserService = currentUserService;
    }

    @Transactional(readOnly = true)
    public List<AlertResponse> findAll(Long requestedCompanyId) {
        Long companyId = resolveReadCompanyId(requestedCompanyId);
        return alertRepository.findAllByCompanyIdOrderByCreatedAtDesc(companyId).stream()
                .map(AlertMapper::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<AlertResponse> findUnread(Long requestedCompanyId) {
        Long companyId = resolveReadCompanyId(requestedCompanyId);
        return alertRepository.findByReadFalseAndCompanyIdOrderByCreatedAtDesc(companyId).stream()
                .map(AlertMapper::toResponse)
                .toList();
    }

    @Transactional
    public AlertResponse markAsRead(Long id) {
        currentUserService.assertCanModify();
        Alert alert = getAccessibleAlert(id);
        alert.setRead(true);
        return AlertMapper.toResponse(alertRepository.save(alert));
    }

    @Transactional
    public void checkAndCreateLowStockAlert(Long productId, Long warehouseId) {
        Stock stock = stockRepository.findByProductIdAndWarehouseId(productId, warehouseId)
                .orElse(null);
        if (stock == null) {
            return;
        }

        Product product = stock.getProduct();
        Long companyId = stock.getCompany().getId();

        if (stock.getQuantity() <= product.getMinThreshold()) {
            if (!alertRepository.existsByProductIdAndWarehouseIdAndReadFalseAndCompanyId(
                    productId, warehouseId, companyId)) {
                Alert alert = new Alert();
                alert.setCompany(stock.getCompany());
                alert.setProduct(product);
                alert.setWarehouse(stock.getWarehouse());
                alert.setType(AlertType.LOW_STOCK);
                alert.setMessage(String.format(
                        "Low stock alert: product %s has quantity %d in %s. Minimum threshold is %d.",
                        product.getName(),
                        stock.getQuantity(),
                        stock.getWarehouse().getName(),
                        product.getMinThreshold()));
                alert.setRead(false);
                alertRepository.save(alert);
            }
        }
    }

    private Alert getAccessibleAlert(Long id) {
        if (currentUserService.isSuperAdmin()) {
            return alertRepository.findById(id)
                    .orElseThrow(() -> new NotFoundException("Alert not found"));
        }
        Long companyId = currentUserService.requireCompanyId();
        return alertRepository.findByIdAndCompanyId(id, companyId)
                .orElseThrow(() -> new NotFoundException("Alert not found"));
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
