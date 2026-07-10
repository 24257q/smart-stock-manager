package com.example.stockmanager.stock;

import com.example.stockmanager.event.StockLevelCheckRequestedEvent;
import com.example.stockmanager.event.StockMovementCompletedEvent;
import org.springframework.context.ApplicationEventPublisher;
import com.example.stockmanager.audit.AuditAction;
import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.common.ForbiddenException;
import com.example.stockmanager.common.NotFoundException;
import com.example.stockmanager.company.CompanyService;
import com.example.stockmanager.movement.MovementMapper;
import com.example.stockmanager.movement.MovementType;
import com.example.stockmanager.movement.StockMovement;
import com.example.stockmanager.movement.StockMovementRepository;
import com.example.stockmanager.movement.StockMovementResponse;
import com.example.stockmanager.product.Product;
import com.example.stockmanager.product.ProductService;
import com.example.stockmanager.user.Role;
import com.example.stockmanager.warehouse.Warehouse;
import com.example.stockmanager.warehouse.WarehouseService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class StockService {

    private final StockRepository stockRepository;
    private final StockMovementRepository stockMovementRepository;
    private final ProductService productService;
    private final WarehouseService warehouseService;
    private final CompanyService companyService;
    private final CurrentUserService currentUserService;
    private final ApplicationEventPublisher applicationEventPublisher;

    public StockService(
            StockRepository stockRepository,
            StockMovementRepository stockMovementRepository,
            ProductService productService,
            WarehouseService warehouseService,
            CompanyService companyService,
            CurrentUserService currentUserService,
            ApplicationEventPublisher applicationEventPublisher) {
        this.stockRepository = stockRepository;
        this.stockMovementRepository = stockMovementRepository;
        this.productService = productService;
        this.warehouseService = warehouseService;
        this.companyService = companyService;
        this.currentUserService = currentUserService;
        this.applicationEventPublisher = applicationEventPublisher;
    }

    @Transactional(readOnly = true)
    public List<StockResponse> findAll(Long requestedCompanyId) {
        currentUserService.assertNotStockTransporter();
        Long companyId = resolveReadCompanyId(requestedCompanyId);
        return stockRepository.findAllByCompanyId(companyId).stream()
                .map(StockMapper::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<StockResponse> findLowStocks(Long requestedCompanyId) {
        currentUserService.assertNotStockTransporter();
        Long companyId = resolveReadCompanyId(requestedCompanyId);
        return stockRepository.findLowStockByCompanyId(companyId).stream()
                .map(StockMapper::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<StockResponse> findByProduct(Long productId) {
        currentUserService.assertNotStockTransporter();
        Product product = productService.getAccessibleProduct(productId);
        Long companyId = product.getCompany().getId();
        return stockRepository.findAllByProductIdAndCompanyId(productId, companyId).stream()
                .map(StockMapper::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<StockResponse> findByWarehouse(Long warehouseId) {
        currentUserService.assertNotStockTransporter();
        Warehouse warehouse = warehouseService.getAccessibleWarehouse(warehouseId);
        Long companyId = warehouse.getCompany().getId();
        return stockRepository.findAllByWarehouseIdAndCompanyId(warehouseId, companyId).stream()
                .map(StockMapper::toResponse)
                .toList();
    }

    @Transactional
    public StockMovementResponse increaseStock(Long productId, Long warehouseId, Integer quantity, String reason) {
        return increaseStockForOperation(productId, warehouseId, quantity, reason, null);
    }

    @Transactional
    public StockMovementResponse increaseStockForOperation(
            Long productId,
            Long warehouseId,
            Integer quantity,
            String reason,
            com.example.stockmanager.operation.StockOperation operation) {
        currentUserService.assertCanModify();
        assertCanPerformMovements();

        Long companyId = resolveWriteCompanyId(productId, warehouseId);
        Product product = getProductInCompany(productId, companyId);
        Warehouse warehouse = getWarehouseInCompany(warehouseId, companyId);

        Stock stock = stockRepository
                .findByProductIdAndWarehouseIdAndCompanyIdForUpdate(productId, warehouseId, companyId)
                .orElseGet(() -> createNewStock(product, warehouse, companyId));

        int previousQuantity = stock.getQuantity();
        int newQuantity = previousQuantity + quantity;
        stock.setQuantity(newQuantity);
        stockRepository.save(stock);

        StockMovement movement = createMovement(
                companyId, product, null, warehouse,
                MovementType.IN, quantity, previousQuantity, newQuantity, reason);
        if (operation != null) {
            movement.setOperation(operation);
        }
        StockMovement saved = stockMovementRepository.save(movement);

        publishStockEvents(saved, AuditAction.STOCK_IN, companyId, productId, warehouseId, product.getName(), warehouse.getName());
        return MovementMapper.toResponse(saved);
    }

    @Transactional
    public StockMovementResponse decreaseStock(Long productId, Long warehouseId, Integer quantity, String reason) {
        return decreaseStockForOperation(productId, warehouseId, quantity, reason, null);
    }

    @Transactional
    public StockMovementResponse decreaseStockForOperation(
            Long productId,
            Long warehouseId,
            Integer quantity,
            String reason,
            com.example.stockmanager.operation.StockOperation operation) {
        currentUserService.assertCanModify();
        assertCanPerformMovements();
        return doDecreaseStock(productId, warehouseId, quantity, reason, operation);
    }

    private StockMovementResponse doDecreaseStock(
            Long productId,
            Long warehouseId,
            Integer quantity,
            String reason,
            com.example.stockmanager.operation.StockOperation operation) {
        Long companyId = resolveWriteCompanyId(productId, warehouseId);
        Product product = getProductInCompany(productId, companyId);
        Warehouse warehouse = getWarehouseInCompany(warehouseId, companyId);

        Stock stock = stockRepository
                .findByProductIdAndWarehouseIdAndCompanyIdForUpdate(productId, warehouseId, companyId)
                .orElseThrow(() -> new BadRequestException("Stock not found for this product and warehouse"));

        int previousQuantity = stock.getQuantity();
        if (previousQuantity < quantity) {
            throw new BadRequestException("Insufficient stock");
        }

        int newQuantity = previousQuantity - quantity;
        stock.setQuantity(newQuantity);
        stockRepository.save(stock);

        StockMovement movement = createMovement(
                companyId, product, warehouse, null,
                MovementType.OUT, quantity, previousQuantity, newQuantity, reason);
        if (operation != null) {
            movement.setOperation(operation);
        }
        StockMovement saved = stockMovementRepository.save(movement);

        publishStockEvents(saved, AuditAction.STOCK_OUT, companyId, productId, warehouseId, product.getName(), warehouse.getName());
        return MovementMapper.toResponse(saved);
    }

    @Transactional
    public StockMovementResponse transferStock(
            Long productId,
            Long sourceWarehouseId,
            Long destinationWarehouseId,
            Integer quantity,
            String reason) {
        currentUserService.assertCanModify();
        assertCanCreateDirectTransfer();
        return transferStockForOperation(productId, sourceWarehouseId, destinationWarehouseId, quantity, reason, null);
    }

    @Transactional
    public StockMovementResponse transferStockForOperation(
            Long productId,
            Long sourceWarehouseId,
            Long destinationWarehouseId,
            Integer quantity,
            String reason,
            com.example.stockmanager.operation.StockOperation operation) {
        currentUserService.assertCanModify();
        if (operation == null) {
            assertCanCreateDirectTransfer();
        }
        return doTransferStock(productId, sourceWarehouseId, destinationWarehouseId, quantity, reason, operation);
    }

    private StockMovementResponse doTransferStock(
            Long productId,
            Long sourceWarehouseId,
            Long destinationWarehouseId,
            Integer quantity,
            String reason,
            com.example.stockmanager.operation.StockOperation operation) {
        if (sourceWarehouseId.equals(destinationWarehouseId)) {
            throw new BadRequestException("Source and destination warehouses must be different");
        }

        Long companyId = resolveWriteCompanyId(productId, sourceWarehouseId);
        Product product = getProductInCompany(productId, companyId);
        Warehouse sourceWarehouse = getWarehouseInCompany(sourceWarehouseId, companyId);
        Warehouse destinationWarehouse = getWarehouseInCompany(destinationWarehouseId, companyId);

        Stock sourceStock = stockRepository
                .findByProductIdAndWarehouseIdAndCompanyIdForUpdate(productId, sourceWarehouseId, companyId)
                .orElseThrow(() -> new BadRequestException("Source stock not found"));

        int sourcePrevious = sourceStock.getQuantity();
        if (sourcePrevious < quantity) {
            throw new BadRequestException("Insufficient stock in source warehouse");
        }

        int sourceNew = sourcePrevious - quantity;
        sourceStock.setQuantity(sourceNew);
        stockRepository.save(sourceStock);

        Stock destinationStock = stockRepository
                .findByProductIdAndWarehouseIdAndCompanyIdForUpdate(productId, destinationWarehouseId, companyId)
                .orElseGet(() -> createNewStock(product, destinationWarehouse, companyId));

        int destinationPrevious = destinationStock.getQuantity();
        int destinationNew = destinationPrevious + quantity;
        destinationStock.setQuantity(destinationNew);
        stockRepository.save(destinationStock);

        StockMovement movement = createMovement(
                companyId, product, sourceWarehouse, destinationWarehouse,
                MovementType.TRANSFER, quantity, sourcePrevious, sourceNew, reason);
        if (operation != null) {
            movement.setOperation(operation);
        }
        StockMovement saved = stockMovementRepository.save(movement);

        publishStockEvents(saved, AuditAction.STOCK_TRANSFER, companyId, productId, sourceWarehouseId,
                product.getName(), sourceWarehouse.getName() + " -> " + destinationWarehouse.getName());
        applicationEventPublisher.publishEvent(new StockLevelCheckRequestedEvent(productId, destinationWarehouseId));
        return MovementMapper.toResponse(saved);
    }

    @Transactional
    public StockMovementResponse executeTransportTransfer(
            Long productId,
            Long sourceWarehouseId,
            Long destinationWarehouseId,
            Integer quantity,
            String reason) {
        return applyTransferOnTransportComplete(
                productId, sourceWarehouseId, destinationWarehouseId, quantity, reason, null);
    }

    /**
     * Applies warehouse transfer when a transporter completes a transport task.
     * Does not require stock movement role permissions.
     */
    @Transactional
    public StockMovementResponse applyTransferOnTransportComplete(
            Long productId,
            Long sourceWarehouseId,
            Long destinationWarehouseId,
            Integer quantity,
            String reason,
            com.example.stockmanager.operation.StockOperation operation) {
        return doTransferStock(
                productId, sourceWarehouseId, destinationWarehouseId, quantity, reason, operation);
    }

    /**
     * Applies stock output linked to an operation (e.g. client delivery created by staff).
     */
    @Transactional
    public StockMovementResponse applyOutputForOperation(
            Long productId,
            Long warehouseId,
            Integer quantity,
            String reason,
            com.example.stockmanager.operation.StockOperation operation) {
        return doDecreaseStock(productId, warehouseId, quantity, reason, operation);
    }

    @Transactional
    @Deprecated
    public StockMovementResponse executeTransportOut(
            Long productId,
            Long sourceWarehouseId,
            Integer quantity,
            String reason,
            com.example.stockmanager.operation.StockOperation operation) {
        return applyOutputForOperation(productId, sourceWarehouseId, quantity, reason, operation);
    }

    @Transactional(readOnly = true)
    public Long resolveCompanyIdForWarehouse(Long warehouseId) {
        Warehouse warehouse = warehouseService.getAccessibleWarehouse(warehouseId);
        return warehouse.getCompany().getId();
    }

    @Transactional(readOnly = true)
    public com.example.stockmanager.movement.StockMovement getMovementEntity(Long movementId) {
        return stockMovementRepository.findById(movementId)
                .orElseThrow(() -> new NotFoundException("Stock movement not found"));
    }

    @Transactional
    public StockMovementResponse adjustStock(Long productId, Long warehouseId, Integer newQuantity, String reason) {
        currentUserService.assertCanModify();
        assertCanAdjust();

        Long companyId = resolveWriteCompanyId(productId, warehouseId);
        Product product = getProductInCompany(productId, companyId);
        Warehouse warehouse = getWarehouseInCompany(warehouseId, companyId);

        Stock stock = stockRepository
                .findByProductIdAndWarehouseIdAndCompanyIdForUpdate(productId, warehouseId, companyId)
                .orElseGet(() -> createNewStock(product, warehouse, companyId));

        int previousQuantity = stock.getQuantity();
        int adjustmentQuantity = Math.abs(newQuantity - previousQuantity);
        stock.setQuantity(newQuantity);
        stockRepository.save(stock);

        StockMovement movement = createMovement(
                companyId, product, warehouse, warehouse,
                MovementType.ADJUSTMENT, adjustmentQuantity, previousQuantity, newQuantity, reason);
        StockMovement saved = stockMovementRepository.save(movement);

        publishStockEvents(saved, AuditAction.STOCK_ADJUSTMENT, companyId, productId, warehouseId, product.getName(), warehouse.getName());
        return MovementMapper.toResponse(saved);
    }

    @Transactional(readOnly = true)
    public StockResponse getCurrentStock(Long productId, Long warehouseId) {
        Long companyId = resolveWriteCompanyId(productId, warehouseId);
        Stock stock = stockRepository.findByProductIdAndWarehouseIdAndCompanyId(productId, warehouseId, companyId)
                .orElseThrow(() -> new NotFoundException("Stock not found for this product and warehouse"));
        return StockMapper.toResponse(stock);
    }

    @Transactional(readOnly = true)
    public boolean checkLowStock(Long productId, Long warehouseId) {
        Long companyId = resolveWriteCompanyId(productId, warehouseId);
        return stockRepository.findByProductIdAndWarehouseIdAndCompanyId(productId, warehouseId, companyId)
                .map(stock -> stock.getQuantity() <= stock.getProduct().getMinThreshold())
                .orElse(false);
    }

    private Stock createNewStock(Product product, Warehouse warehouse, Long companyId) {
        Stock stock = new Stock();
        stock.setCompany(companyService.getCompanyOrThrow(companyId));
        stock.setProduct(product);
        stock.setWarehouse(warehouse);
        stock.setQuantity(0);
        return stockRepository.save(stock);
    }

    private StockMovement createMovement(
            Long companyId,
            Product product,
            Warehouse sourceWarehouse,
            Warehouse destinationWarehouse,
            MovementType type,
            Integer quantity,
            Integer previousQuantity,
            Integer newQuantity,
            String reason) {
        StockMovement movement = new StockMovement();
        movement.setCompany(companyService.getCompanyOrThrow(companyId));
        movement.setProduct(product);
        movement.setSourceWarehouse(sourceWarehouse);
        movement.setDestinationWarehouse(destinationWarehouse);
        movement.setUser(currentUserService.getCurrentUser());
        movement.setType(type);
        movement.setQuantity(quantity);
        movement.setPreviousQuantity(previousQuantity);
        movement.setNewQuantity(newQuantity);
        movement.setReason(reason);
        return movement;
    }

    private Product getProductInCompany(Long productId, Long companyId) {
        Product product = productService.getAccessibleProduct(productId);
        if (!product.getCompany().getId().equals(companyId)) {
            throw new BadRequestException("Product does not belong to your company");
        }
        return product;
    }

    private Warehouse getWarehouseInCompany(Long warehouseId, Long companyId) {
        Warehouse warehouse = warehouseService.getAccessibleWarehouse(warehouseId);
        if (!warehouse.getCompany().getId().equals(companyId)) {
            throw new BadRequestException("Warehouse does not belong to your company");
        }
        return warehouse;
    }

    private Long resolveWriteCompanyId(Long productId, Long warehouseId) {
        if (currentUserService.isSuperAdmin()) {
            Product product = productService.getAccessibleProduct(productId);
            Warehouse warehouse = warehouseService.getAccessibleWarehouse(warehouseId);
            if (!product.getCompany().getId().equals(warehouse.getCompany().getId())) {
                throw new BadRequestException("Product and warehouse must belong to the same company");
            }
            return product.getCompany().getId();
        }
        return currentUserService.requireCompanyId();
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

    private void assertCanPerformMovements() {
        if (!currentUserService.isSuperAdmin()
                && !currentUserService.hasAnyRole(
                        Role.COMPANY_ADMIN, Role.STOCK_MANAGER, Role.INVENTORY_EMPLOYEE)) {
            throw new ForbiddenException("You do not have permission to perform stock movements");
        }
    }

    private void assertCanCreateDirectTransfer() {
        if (!currentUserService.isSuperAdmin()
                && !currentUserService.hasAnyRole(
                        Role.COMPANY_ADMIN, Role.STOCK_MANAGER, Role.INVENTORY_EMPLOYEE)) {
            throw new ForbiddenException(
                    "Direct transfers require stock manager permissions. Use transport tasks for transporters.");
        }
    }

    private void assertCanAdjust() {
        if (!currentUserService.isSuperAdmin()
                && !currentUserService.hasAnyRole(Role.COMPANY_ADMIN, Role.STOCK_MANAGER)) {
            throw new ForbiddenException("Only stock managers and company admins can adjust stock");
        }
    }

    private void publishStockEvents(
            StockMovement movement,
            AuditAction action,
            Long companyId,
            Long productId,
            Long warehouseId,
            String productName,
            String warehouseInfo) {
        var user = currentUserService.getCurrentUser();
        applicationEventPublisher.publishEvent(new StockLevelCheckRequestedEvent(productId, warehouseId));
        applicationEventPublisher.publishEvent(new StockMovementCompletedEvent(
                movement.getId(),
                movement.getType(),
                movement.getQuantity(),
                movement.getPreviousQuantity(),
                movement.getNewQuantity(),
                action,
                companyId,
                productId,
                productName,
                warehouseInfo,
                user.getId(),
                user.getEmail()));
    }
}
