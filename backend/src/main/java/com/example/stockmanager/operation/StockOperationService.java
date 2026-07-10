package com.example.stockmanager.operation;

import com.example.stockmanager.audit.AuditAction;
import com.example.stockmanager.audit.AuditLogService;
import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.company.CompanyService;
import com.example.stockmanager.maps.GoogleMapsUrlResolver;
import com.example.stockmanager.movement.MovementMapper;
import com.example.stockmanager.movement.MovementType;
import com.example.stockmanager.movement.StockMovementResponse;
import com.example.stockmanager.stock.StockService;
import com.example.stockmanager.transport.TransportTaskService;
import com.example.stockmanager.user.User;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;

@Service
public class StockOperationService {

    private final StockOperationRepository stockOperationRepository;
    private final StockService stockService;
    private final TransportTaskService transportTaskService;
    private final CompanyService companyService;
    private final CurrentUserService currentUserService;
    private final AuditLogService auditLogService;
    private final GoogleMapsUrlResolver googleMapsUrlResolver;

    public StockOperationService(
            StockOperationRepository stockOperationRepository,
            StockService stockService,
            TransportTaskService transportTaskService,
            CompanyService companyService,
            CurrentUserService currentUserService,
            AuditLogService auditLogService,
            GoogleMapsUrlResolver googleMapsUrlResolver) {
        this.stockOperationRepository = stockOperationRepository;
        this.stockService = stockService;
        this.transportTaskService = transportTaskService;
        this.companyService = companyService;
        this.currentUserService = currentUserService;
        this.auditLogService = auditLogService;
        this.googleMapsUrlResolver = googleMapsUrlResolver;
    }

    @Transactional
    public StockOperationResponse batchIn(BatchInRequest request) {
        User user = currentUserService.getCurrentUser();
        Long companyId = currentUserService.isSuperAdmin()
                ? stockService.resolveCompanyIdForWarehouse(request.destinationWarehouseId())
                : currentUserService.requireCompanyId();

        StockOperation operation = createOperation(companyId, user, MovementType.IN, request.reason(), false, null, null, null, null);
        List<StockMovementResponse> movements = new ArrayList<>();

        for (OperationLineRequest line : request.lines()) {
            movements.add(stockService.increaseStockForOperation(
                    line.productId(),
                    request.destinationWarehouseId(),
                    line.quantity(),
                    request.reason(),
                    operation));
        }

        recordBatchAudit(operation, movements, AuditAction.STOCK_OPERATION_BATCH, "Stock input batch");
        return toResponse(operation, movements, null);
    }

    @Transactional
    public StockOperationResponse batchOut(BatchOutRequest request) {
        if (request.deliveryRequired()) {
            return createDeliveryOut(request);
        }

        User user = currentUserService.getCurrentUser();
        Long companyId = currentUserService.isSuperAdmin()
                ? stockService.resolveCompanyIdForWarehouse(request.sourceWarehouseId())
                : currentUserService.requireCompanyId();

        StockOperation operation = createOperation(companyId, user, MovementType.OUT, request.reason(), false, null, null, null, null);
        List<StockMovementResponse> movements = new ArrayList<>();

        for (OperationLineRequest line : request.lines()) {
            movements.add(stockService.decreaseStockForOperation(
                    line.productId(),
                    request.sourceWarehouseId(),
                    line.quantity(),
                    request.reason(),
                    operation));
        }

        recordBatchAudit(operation, movements, AuditAction.STOCK_OPERATION_BATCH, "Stock output batch");
        return toResponse(operation, movements, null);
    }

    @Transactional
    public StockOperationResponse batchTransfer(BatchTransferRequest request) {
        if (request.sourceWarehouseId().equals(request.destinationWarehouseId())) {
            throw new BadRequestException("Source and destination warehouses must be different");
        }

        User user = currentUserService.getCurrentUser();
        Long companyId = currentUserService.isSuperAdmin()
                ? stockService.resolveCompanyIdForWarehouse(request.sourceWarehouseId())
                : currentUserService.requireCompanyId();

        StockOperation operation = createOperation(companyId, user, MovementType.TRANSFER, request.reason(), false, null, null, null, null);

        if (request.requestTransport()) {
            var transport = transportTaskService.createFromOperation(
                    operation,
                    request.sourceWarehouseId(),
                    request.destinationWarehouseId(),
                    request.lines(),
                    request.reason());
            recordBatchAudit(operation, List.of(), AuditAction.STOCK_OPERATION_BATCH, "Transfer batch requested (transport)");
            return toResponse(operation, List.of(), transport.id());
        }

        List<StockMovementResponse> movements = new ArrayList<>();
        for (OperationLineRequest line : request.lines()) {
            movements.add(stockService.transferStockForOperation(
                    line.productId(),
                    request.sourceWarehouseId(),
                    request.destinationWarehouseId(),
                    line.quantity(),
                    request.reason(),
                    operation));
        }

        recordBatchAudit(operation, movements, AuditAction.STOCK_OPERATION_BATCH, "Stock transfer batch");
        return toResponse(operation, movements, null);
    }

    private StockOperationResponse createDeliveryOut(BatchOutRequest request) {
        if (request.clientName() == null || request.clientName().isBlank()) {
            throw new BadRequestException("Client name is required for delivery");
        }
        if (request.deliveryMapsUrl() == null || request.deliveryMapsUrl().isBlank()) {
            throw new BadRequestException("Google Maps URL is required for delivery");
        }

        double[] coords = googleMapsUrlResolver.resolveCoordinates(request.deliveryMapsUrl());
        User user = currentUserService.getCurrentUser();
        Long companyId = currentUserService.isSuperAdmin()
                ? stockService.resolveCompanyIdForWarehouse(request.sourceWarehouseId())
                : currentUserService.requireCompanyId();

        StockOperation operation = createOperation(
                companyId,
                user,
                MovementType.OUT,
                request.reason(),
                true,
                request.clientName().trim(),
                request.deliveryMapsUrl().trim(),
                coords[0],
                coords[1]);

        List<StockMovementResponse> movements = new ArrayList<>();
        for (OperationLineRequest line : request.lines()) {
            movements.add(stockService.decreaseStockForOperation(
                    line.productId(),
                    request.sourceWarehouseId(),
                    line.quantity(),
                    request.reason(),
                    operation));
        }

        var transport = transportTaskService.createClientDelivery(
                operation,
                request.sourceWarehouseId(),
                request.lines(),
                request.reason());

        auditLogService.record(
                AuditAction.DELIVERY_CREATED,
                "TransportTask",
                transport.id(),
                "Client delivery created for " + request.clientName(),
                null,
                companyId);

        return toResponse(operation, movements, transport.id());
    }

    private StockOperation createOperation(
            Long companyId,
            User user,
            MovementType type,
            String reason,
            boolean deliveryRequired,
            String clientName,
            String deliveryMapsUrl,
            Double deliveryLatitude,
            Double deliveryLongitude) {
        StockOperation operation = new StockOperation();
        operation.setCompany(companyService.getCompanyOrThrow(companyId));
        operation.setUser(user);
        operation.setType(type);
        operation.setReason(reason);
        operation.setDeliveryRequired(deliveryRequired);
        operation.setClientName(clientName);
        operation.setDeliveryMapsUrl(deliveryMapsUrl);
        operation.setDeliveryLatitude(deliveryLatitude);
        operation.setDeliveryLongitude(deliveryLongitude);
        return stockOperationRepository.save(operation);
    }

    private void recordBatchAudit(
            StockOperation operation,
            List<StockMovementResponse> movements,
            AuditAction action,
            String prefix) {
        String description = prefix + " #" + operation.getId() + " (" + movements.size() + " line(s))";
        auditLogService.record(
                action,
                "StockOperation",
                operation.getId(),
                description,
                null,
                operation.getCompany().getId());
    }

    private StockOperationResponse toResponse(
            StockOperation operation,
            List<StockMovementResponse> movements,
            Long transportTaskId) {
        return new StockOperationResponse(
                operation.getId(),
                operation.getCompany().getId(),
                operation.getType(),
                operation.getReason(),
                operation.isDeliveryRequired(),
                operation.getClientName(),
                operation.getDeliveryMapsUrl(),
                operation.getDeliveryLatitude(),
                operation.getDeliveryLongitude(),
                transportTaskId,
                movements,
                operation.getCreatedAt());
    }
}
