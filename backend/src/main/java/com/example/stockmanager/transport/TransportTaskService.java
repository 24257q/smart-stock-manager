package com.example.stockmanager.transport;

import com.example.stockmanager.audit.AuditAction;
import com.example.stockmanager.audit.AuditLogService;
import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.CurrentUserService;
import com.example.stockmanager.common.ForbiddenException;
import com.example.stockmanager.common.NotFoundException;
import com.example.stockmanager.company.CompanyService;
import com.example.stockmanager.email.TransportEmailService;
import com.example.stockmanager.movement.StockMovement;
import com.example.stockmanager.movement.StockMovementResponse;
import com.example.stockmanager.operation.OperationLineRequest;
import com.example.stockmanager.operation.StockOperation;
import com.example.stockmanager.product.Product;
import com.example.stockmanager.product.ProductService;
import com.example.stockmanager.stock.StockRepository;
import com.example.stockmanager.stock.StockService;
import com.example.stockmanager.user.Role;
import com.example.stockmanager.user.User;
import com.example.stockmanager.warehouse.Warehouse;
import com.example.stockmanager.warehouse.WarehouseService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

@Service
public class TransportTaskService {

    private final TransportTaskRepository transportTaskRepository;
    private final TransportTaskItemRepository transportTaskItemRepository;
    private final StockService stockService;
    private final StockRepository stockRepository;
    private final ProductService productService;
    private final WarehouseService warehouseService;
    private final CompanyService companyService;
    private final CurrentUserService currentUserService;
    private final AuditLogService auditLogService;
    private final TransportEmailService transportEmailService;
    private final TransportNotificationService transportNotificationService;

    public TransportTaskService(
            TransportTaskRepository transportTaskRepository,
            TransportTaskItemRepository transportTaskItemRepository,
            StockService stockService,
            StockRepository stockRepository,
            ProductService productService,
            WarehouseService warehouseService,
            CompanyService companyService,
            CurrentUserService currentUserService,
            AuditLogService auditLogService,
            TransportEmailService transportEmailService,
            TransportNotificationService transportNotificationService) {
        this.transportTaskRepository = transportTaskRepository;
        this.transportTaskItemRepository = transportTaskItemRepository;
        this.stockService = stockService;
        this.stockRepository = stockRepository;
        this.productService = productService;
        this.warehouseService = warehouseService;
        this.companyService = companyService;
        this.currentUserService = currentUserService;
        this.auditLogService = auditLogService;
        this.transportEmailService = transportEmailService;
        this.transportNotificationService = transportNotificationService;
    }

    @Transactional(readOnly = true)
    public List<TransportTaskResponse> findAll(Long requestedCompanyId, TransportStatus statusFilter) {
        Long companyId = resolveReadCompanyId(requestedCompanyId);
        User user = currentUserService.getCurrentUser();

        if (currentUserService.hasRole(Role.STOCK_TRANSPORTER)) {
            return findForTransporter(companyId, user.getId(), statusFilter);
        }

        List<TransportTask> tasks = statusFilter != null
                ? transportTaskRepository.findByCompanyIdAndStatusOrderByCreatedAtDesc(companyId, statusFilter)
                : transportTaskRepository.findByCompanyIdAndStatusInOrderByCreatedAtDesc(
                        companyId,
                        List.of(
                                TransportStatus.AVAILABLE,
                                TransportStatus.IN_PROGRESS,
                                TransportStatus.COMPLETED,
                                TransportStatus.CANCELLED));

        return tasks.stream().map(this::toResponseWithItems).toList();
    }

    @Transactional(readOnly = true)
    public TransportTaskResponse findById(Long id) {
        return toResponseWithItems(getAccessibleTask(id));
    }

    @Transactional(readOnly = true)
    public TransportTask getAccessibleTaskEntity(Long id) {
        return getAccessibleTask(id);
    }

    @Transactional
    public TransportTaskResponse create(TransportTaskRequest request, Long requestedCompanyId) {
        currentUserService.assertCanModify();
        assertCanCreateTransportTask();

        if (request.destinationWarehouseId() == null
                || request.sourceWarehouseId().equals(request.destinationWarehouseId())) {
            throw new BadRequestException("Source and destination warehouses must be different");
        }

        Long companyId = currentUserService.isSuperAdmin()
                ? currentUserService.resolveCompanyScope(requestedCompanyId)
                : currentUserService.requireCompanyId();

        List<OperationLineRequest> lines = List.of(
                new OperationLineRequest(request.productId(), request.quantity()));

        return createWarehouseTransferTask(
                companyId,
                request.sourceWarehouseId(),
                request.destinationWarehouseId(),
                lines,
                request.reason(),
                null,
                TransportTaskType.WAREHOUSE_TRANSFER);
    }

    @Transactional
    public TransportTaskResponse createFromOperation(
            StockOperation operation,
            Long sourceWarehouseId,
            Long destinationWarehouseId,
            List<OperationLineRequest> lines,
            String reason) {
        assertCanCreateTransportTask();
        return createWarehouseTransferTask(
                operation.getCompany().getId(),
                sourceWarehouseId,
                destinationWarehouseId,
                lines,
                reason,
                operation,
                TransportTaskType.WAREHOUSE_TRANSFER);
    }

    @Transactional
    public TransportTaskResponse createClientDelivery(
            StockOperation operation,
            Long sourceWarehouseId,
            List<OperationLineRequest> lines,
            String reason) {
        assertCanCreateTransportTask();
        Long companyId = operation.getCompany().getId();
        Warehouse source = warehouseService.getAccessibleWarehouse(sourceWarehouseId);
        if (!source.getCompany().getId().equals(companyId)) {
            throw new ForbiddenException("Warehouse not in company scope");
        }

        OperationLineRequest firstLine = lines.get(0);
        Product firstProduct = productService.getAccessibleProduct(firstLine.productId());
        int totalQty = lines.stream().mapToInt(OperationLineRequest::quantity).sum();
        User creator = currentUserService.getCurrentUser();

        TransportTask task = new TransportTask();
        task.setCompany(companyService.getCompanyOrThrow(companyId));
        task.setProduct(firstProduct);
        task.setSourceWarehouse(source);
        task.setDestinationWarehouse(null);
        task.setQuantity(totalQty);
        task.setReason(reason);
        task.setTaskType(TransportTaskType.CLIENT_DELIVERY);
        task.setOperation(operation);
        task.setClientName(operation.getClientName());
        task.setDeliveryMapsUrl(operation.getDeliveryMapsUrl());
        task.setDeliveryLatitude(operation.getDeliveryLatitude());
        task.setDeliveryLongitude(operation.getDeliveryLongitude());
        task.setStatus(TransportStatus.AVAILABLE);
        task.setCreatedBy(creator);

        TransportTask saved = transportTaskRepository.save(task);
        saveItems(saved, lines, companyId);
        notifyTaskCreated(saved);
        return toResponseWithItems(saved);
    }

    @Transactional(readOnly = true)
    public TransportTaskResponse findDeliveryById(Long id) {
        TransportTask task = getAccessibleTask(id);
        if (task.getTaskType() != TransportTaskType.CLIENT_DELIVERY) {
            throw new NotFoundException("Delivery not found");
        }
        return toResponseWithItems(task);
    }

    @Transactional(readOnly = true)
    public List<TransportTaskResponse> findDeliveries(Long requestedCompanyId, TransportStatus statusFilter) {
        Long companyId = resolveReadCompanyId(requestedCompanyId);
        User user = currentUserService.getCurrentUser();

        if (currentUserService.hasRole(Role.STOCK_TRANSPORTER)) {
            return findDeliveriesForTransporter(companyId, user.getId(), statusFilter);
        }

        List<TransportTask> tasks = statusFilter != null
                ? transportTaskRepository.findByCompanyIdAndTaskTypeAndStatusOrderByCreatedAtDesc(
                        companyId, TransportTaskType.CLIENT_DELIVERY, statusFilter)
                : transportTaskRepository.findByCompanyIdAndTaskTypeAndStatusOrderByCreatedAtDesc(
                        companyId, TransportTaskType.CLIENT_DELIVERY, TransportStatus.AVAILABLE);

        return tasks.stream().map(this::toResponseWithItems).toList();
    }

    @Transactional
    public TransportTaskResponse takeDelivery(Long id) {
        TransportTask task = getAccessibleTask(id);
        if (task.getTaskType() != TransportTaskType.CLIENT_DELIVERY) {
            throw new BadRequestException("This endpoint is only for client deliveries");
        }
        return take(id);
    }

    private List<TransportTaskResponse> findDeliveriesForTransporter(
            Long companyId, Long userId, TransportStatus statusFilter) {
        List<TransportTask> tasks = new ArrayList<>();

        if (statusFilter == null || statusFilter == TransportStatus.AVAILABLE) {
            tasks.addAll(transportTaskRepository.findByCompanyIdAndTaskTypeAndStatusOrderByCreatedAtDesc(
                    companyId, TransportTaskType.CLIENT_DELIVERY, TransportStatus.AVAILABLE));
        }
        if (statusFilter == null || statusFilter == TransportStatus.IN_PROGRESS) {
            tasks.addAll(
                    transportTaskRepository.findByCompanyIdAndTaskTypeAndAssignedUserIdAndStatusOrderByCreatedAtDesc(
                            companyId, TransportTaskType.CLIENT_DELIVERY, userId, TransportStatus.IN_PROGRESS));
        }
        if (statusFilter == TransportStatus.COMPLETED) {
            tasks.addAll(
                    transportTaskRepository.findByCompanyIdAndTaskTypeAndAssignedUserIdAndStatusOrderByCreatedAtDesc(
                            companyId, TransportTaskType.CLIENT_DELIVERY, userId, TransportStatus.COMPLETED));
        }

        return tasks.stream().distinct().map(this::toResponseWithItems).toList();
    }

    @Transactional
    public TransportTaskResponse take(Long id) {
        currentUserService.assertCanModify();
        assertIsTransporter();

        TransportTask task = getAccessibleTask(id);
        if (task.getStatus() != TransportStatus.AVAILABLE) {
            throw new BadRequestException("This transport is no longer available");
        }

        User transporter = currentUserService.getCurrentUser();
        task.setStatus(TransportStatus.IN_PROGRESS);
        task.setAssignedUser(transporter);
        task.setAssignedAt(LocalDateTime.now());

        TransportTask saved = transportTaskRepository.save(task);

        AuditAction takenAction = saved.getTaskType() == TransportTaskType.CLIENT_DELIVERY
                ? AuditAction.DELIVERY_ACCEPTED
                : AuditAction.TRANSPORT_TAKEN;
        auditLogService.record(
                takenAction,
                "TransportTask",
                saved.getId(),
                (saved.getTaskType() == TransportTaskType.CLIENT_DELIVERY ? "Delivery" : "Transport")
                        + " taken by " + transporter.getEmail(),
                null,
                saved.getCompany().getId());

        transportNotificationService.notifyCreatorAccepted(saved, transporter);
        transportEmailService.notifyCreatorTaskAccepted(saved, transporter);

        return toResponseWithItems(saved);
    }

    @Transactional
    public TransportTaskResponse cancel(Long id, TransportCancelRequest request) {
        currentUserService.assertCanModify();
        assertIsTransporter();

        TransportTask task = getAccessibleTask(id);
        if (task.getStatus() != TransportStatus.IN_PROGRESS) {
            throw new BadRequestException("Only in-progress transports can be cancelled");
        }

        User transporter = currentUserService.getCurrentUser();
        if (task.getAssignedUser() == null || !task.getAssignedUser().getId().equals(transporter.getId())) {
            throw new ForbiddenException("Only the assigned transporter can cancel this transport");
        }

        String reason = request.reason().trim();
        if (reason.isBlank()) {
            throw new BadRequestException("Cancellation reason is required");
        }

        task.setCancellationReason(reason);
        task.setCancelledAt(LocalDateTime.now());
        task.setCancelledBy(transporter);
        task.setStatus(TransportStatus.AVAILABLE);
        task.setAssignedUser(null);
        task.setAssignedAt(null);

        TransportTask saved = transportTaskRepository.save(task);

        AuditAction action = task.getTaskType() == TransportTaskType.CLIENT_DELIVERY
                ? AuditAction.DELIVERY_CANCELLED
                : AuditAction.TRANSPORT_CANCELLED;
        auditLogService.record(
                action,
                "TransportTask",
                saved.getId(),
                (task.getTaskType() == TransportTaskType.CLIENT_DELIVERY ? "Delivery" : "Transfer")
                        + " cancelled by " + transporter.getEmail() + ": " + reason,
                null,
                saved.getCompany().getId());

        transportNotificationService.notifyCreatorCancelled(saved, transporter, reason);
        transportNotificationService.notifyTransportersReavailable(saved, reason);
        transportEmailService.notifyCreatorTaskCancelled(saved, transporter, reason);
        transportEmailService.notifyTransportersTaskReavailable(saved, reason);

        return toResponseWithItems(saved);
    }

    @Transactional
    public TransportTaskResponse cancelDelivery(Long id, TransportCancelRequest request) {
        TransportTask task = getAccessibleTask(id);
        if (task.getTaskType() != TransportTaskType.CLIENT_DELIVERY) {
            throw new BadRequestException("This endpoint is only for client deliveries");
        }
        return cancel(id, request);
    }

    @Transactional
    public TransportTaskResponse complete(Long id) {
        TransportTask task = getAccessibleTask(id);
        if (task.getTaskType() == TransportTaskType.CLIENT_DELIVERY) {
            return completeDelivery(id);
        }
        return completeTransfer(id);
    }

    @Transactional
    public TransportTaskResponse completeTransfer(Long id) {
        assertCanCompleteTransport();
        TransportTask task = getAccessibleTask(id);
        assertTransferTask(task);

        Long companyId = task.getCompany().getId();
        List<TransportTaskItem> items = loadTaskItems(task.getId());

        for (TransportTaskItem item : items) {
            validateStockAvailable(
                    item.getProduct().getId(),
                    task.getSourceWarehouse().getId(),
                    companyId,
                    item.getQuantity());
        }

        StockMovement firstMovement = null;
        for (TransportTaskItem item : items) {
            if (task.getDestinationWarehouse() == null) {
                throw new BadRequestException("Destination warehouse is required for transfer completion");
            }
            StockMovementResponse movementResponse = stockService.applyTransferOnTransportComplete(
                    item.getProduct().getId(),
                    task.getSourceWarehouse().getId(),
                    task.getDestinationWarehouse().getId(),
                    item.getQuantity(),
                    task.getReason() != null ? task.getReason() : "Transport completed",
                    task.getOperation());

            StockMovement movementEntity = stockService.getMovementEntity(movementResponse.id());
            item.setStockMovement(movementEntity);
            transportTaskItemRepository.save(item);
            if (firstMovement == null) {
                firstMovement = movementEntity;
            }
        }

        return finalizeCompletion(task, firstMovement);
    }

    @Transactional
    public TransportTaskResponse completeDelivery(Long id) {
        assertCanCompleteTransport();
        TransportTask task = getAccessibleTask(id);
        if (task.getTaskType() != TransportTaskType.CLIENT_DELIVERY) {
            throw new BadRequestException("This endpoint is only for client deliveries");
        }
        assertTransferTask(task);

        List<TransportTaskItem> items = loadTaskItems(task.getId());
        if (items.isEmpty()) {
            throw new BadRequestException("Delivery has no products");
        }

        return finalizeCompletion(task, task.getStockMovement());
    }

    private TransportTaskResponse finalizeCompletion(TransportTask task, StockMovement linkedMovement) {
        User current = currentUserService.getCurrentUser();
        task.setStatus(TransportStatus.COMPLETED);
        task.setCompletedAt(LocalDateTime.now());
        if (linkedMovement != null && task.getStockMovement() == null) {
            task.setStockMovement(linkedMovement);
        }

        TransportTask saved = transportTaskRepository.save(task);

        AuditAction action = task.getTaskType() == TransportTaskType.CLIENT_DELIVERY
                ? AuditAction.DELIVERY_COMPLETED
                : AuditAction.TRANSPORT_COMPLETED;
        auditLogService.record(
                action,
                "TransportTask",
                saved.getId(),
                (task.getTaskType() == TransportTaskType.CLIENT_DELIVERY ? "Delivery" : "Transfer")
                        + " completed by " + current.getEmail(),
                null,
                saved.getCompany().getId());

        transportNotificationService.notifyCreatorCompleted(saved, current);
        transportEmailService.notifyCreatorTaskCompleted(saved, current);

        return toResponseWithItems(saved);
    }

    private void assertTransferTask(TransportTask task) {
        if (task.getStatus() != TransportStatus.IN_PROGRESS) {
            throw new BadRequestException("Transport must be in progress to complete");
        }

        User current = currentUserService.getCurrentUser();
        if (task.getAssignedUser() == null || !task.getAssignedUser().getId().equals(current.getId())) {
            throw new ForbiddenException("Only the assigned transporter can complete this transport");
        }
    }

    private void assertCanCompleteTransport() {
        currentUserService.assertCanModify();
        assertIsTransporter();
    }

    private TransportTaskResponse createWarehouseTransferTask(
            Long companyId,
            Long sourceWarehouseId,
            Long destinationWarehouseId,
            List<OperationLineRequest> lines,
            String reason,
            StockOperation operation,
            TransportTaskType taskType) {
        if (sourceWarehouseId.equals(destinationWarehouseId)) {
            throw new BadRequestException("Source and destination warehouses must be different");
        }

        Warehouse source = warehouseService.getAccessibleWarehouse(sourceWarehouseId);
        Warehouse destination = warehouseService.getAccessibleWarehouse(destinationWarehouseId);

        for (OperationLineRequest line : lines) {
            validateStockAvailable(line.productId(), sourceWarehouseId, companyId, line.quantity());
        }

        OperationLineRequest firstLine = lines.get(0);
        Product firstProduct = productService.getAccessibleProduct(firstLine.productId());
        int totalQty = lines.stream().mapToInt(OperationLineRequest::quantity).sum();
        User creator = currentUserService.getCurrentUser();

        TransportTask task = new TransportTask();
        task.setCompany(companyService.getCompanyOrThrow(companyId));
        task.setProduct(firstProduct);
        task.setSourceWarehouse(source);
        task.setDestinationWarehouse(destination);
        task.setQuantity(totalQty);
        task.setReason(reason);
        task.setTaskType(taskType);
        task.setOperation(operation);
        task.setStatus(TransportStatus.AVAILABLE);
        task.setCreatedBy(creator);

        TransportTask saved = transportTaskRepository.save(task);
        saveItems(saved, lines, companyId);
        notifyTaskCreated(saved);
        return toResponseWithItems(saved);
    }

    private void saveItems(TransportTask task, List<OperationLineRequest> lines, Long companyId) {
        for (OperationLineRequest line : lines) {
            Product product = productService.getAccessibleProduct(line.productId());
            if (!product.getCompany().getId().equals(companyId)) {
                throw new ForbiddenException("Product not in company scope");
            }

            TransportTaskItem item = new TransportTaskItem();
            item.setTransportTask(task);
            item.setProduct(product);
            item.setQuantity(line.quantity());
            transportTaskItemRepository.save(item);
        }
    }

    private TransportTaskResponse toResponseWithItems(TransportTask task) {
        List<TransportTaskItem> items = loadTaskItems(task.getId());
        return TransportTaskMapper.toResponse(task, items);
    }

    private List<TransportTaskItem> loadTaskItems(Long taskId) {
        List<TransportTaskItem> items = transportTaskItemRepository.findByTransportTaskIdWithProduct(taskId);
        if (!items.isEmpty()) {
            return items;
        }
        return transportTaskItemRepository.findByTransportTaskIdOrderByIdAsc(taskId);
    }

    private List<TransportTaskResponse> findForTransporter(
            Long companyId, Long userId, TransportStatus statusFilter) {
        List<TransportTask> tasks = new ArrayList<>();

        if (statusFilter == null || statusFilter == TransportStatus.AVAILABLE) {
            tasks.addAll(transportTaskRepository.findByCompanyIdAndStatusOrderByCreatedAtDesc(
                    companyId, TransportStatus.AVAILABLE));
        }
        if (statusFilter == null || statusFilter == TransportStatus.IN_PROGRESS) {
            tasks.addAll(transportTaskRepository.findByCompanyIdAndAssignedUserIdAndStatusOrderByCreatedAtDesc(
                    companyId, userId, TransportStatus.IN_PROGRESS));
        }
        if (statusFilter == TransportStatus.COMPLETED) {
            tasks.addAll(transportTaskRepository.findByCompanyIdAndAssignedUserIdAndStatusOrderByCreatedAtDesc(
                    companyId, userId, TransportStatus.COMPLETED));
        }

        return tasks.stream()
                .distinct()
                .map(this::toResponseWithItems)
                .toList();
    }

    private TransportTask getAccessibleTask(Long id) {
        if (currentUserService.isSuperAdmin()) {
            return transportTaskRepository.findById(id)
                    .orElseThrow(() -> new NotFoundException("Transport task not found"));
        }
        Long companyId = currentUserService.requireCompanyId();
        return transportTaskRepository.findByIdAndCompanyId(id, companyId)
                .orElseThrow(() -> new NotFoundException("Transport task not found"));
    }

    private void validateStockAvailable(Long productId, Long warehouseId, Long companyId, int quantity) {
        stockRepository
                .findByProductIdAndWarehouseIdAndCompanyId(productId, warehouseId, companyId)
                .filter(stock -> stock.getQuantity() >= quantity)
                .orElseThrow(() -> new BadRequestException("Insufficient stock in source warehouse"));
    }

    private void assertCanCreateTransportTask() {
        if (currentUserService.hasRole(Role.STOCK_TRANSPORTER)) {
            throw new ForbiddenException("Transporters cannot create transport requests");
        }
        if (!currentUserService.isSuperAdmin()
                && !currentUserService.hasAnyRole(
                        Role.COMPANY_ADMIN, Role.STOCK_MANAGER, Role.INVENTORY_EMPLOYEE)) {
            throw new ForbiddenException("You do not have permission to create transport tasks");
        }
    }

    private void assertIsTransporter() {
        if (!currentUserService.isSuperAdmin()
                && !currentUserService.hasRole(Role.STOCK_TRANSPORTER)) {
            throw new ForbiddenException("Only stock transporters can perform this action");
        }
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

    private void notifyTaskCreated(TransportTask task) {
        transportNotificationService.notifyTransportersNewTask(task);
        transportEmailService.notifyTransportersOfNewTask(task);
    }
}
