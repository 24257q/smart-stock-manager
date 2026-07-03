package com.example.stockmanager.movement;

import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.stock.StockService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.List;

@Service
public class StockMovementService {

    private final StockService stockService;
    private final StockMovementRepository stockMovementRepository;
    private final CurrentUserService currentUserService;

    public StockMovementService(
            StockService stockService,
            StockMovementRepository stockMovementRepository,
            CurrentUserService currentUserService) {
        this.stockService = stockService;
        this.stockMovementRepository = stockMovementRepository;
        this.currentUserService = currentUserService;
    }

    @Transactional
    public StockMovementResponse recordIn(InMovementRequest request) {
        return stockService.increaseStock(
                request.productId(),
                request.destinationWarehouseId(),
                request.quantity(),
                request.reason());
    }

    @Transactional
    public StockMovementResponse recordOut(OutMovementRequest request) {
        return stockService.decreaseStock(
                request.productId(),
                request.sourceWarehouseId(),
                request.quantity(),
                request.reason());
    }

    @Transactional
    public StockMovementResponse recordTransfer(TransferMovementRequest request) {
        return stockService.transferStock(
                request.productId(),
                request.sourceWarehouseId(),
                request.destinationWarehouseId(),
                request.quantity(),
                request.reason());
    }

    @Transactional
    public StockMovementResponse recordAdjustment(AdjustmentMovementRequest request) {
        return stockService.adjustStock(
                request.productId(),
                request.warehouseId(),
                request.newQuantity(),
                request.reason());
    }

    @Transactional(readOnly = true)
    public List<StockMovementResponse> getHistory(
            Long requestedCompanyId,
            Long productId,
            Long warehouseId,
            MovementType type,
            Long userId,
            LocalDate startDate,
            LocalDate endDate) {
        Long companyId = resolveReadCompanyId(requestedCompanyId);

        LocalDateTime startDateTime = startDate != null ? startDate.atStartOfDay() : null;
        LocalDateTime endDateTime = endDate != null ? endDate.atTime(LocalTime.MAX) : null;

        MovementHistoryFilter filter = new MovementHistoryFilter(
                productId, warehouseId, type, userId, startDateTime, endDateTime);

        return stockMovementRepository
                .findAll(StockMovementSpecification.withFilter(companyId, filter))
                .stream()
                .map(MovementMapper::toResponse)
                .toList();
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
