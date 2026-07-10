package com.example.stockmanager.transport;

import com.example.stockmanager.product.Product;
import com.example.stockmanager.warehouse.Warehouse;

import java.util.List;

public final class TransportTaskMapper {

    private TransportTaskMapper() {
    }

    public static TransportTaskResponse toResponse(TransportTask task, List<TransportTaskItem> items) {
        Product primaryProduct = task.getProduct();
        Warehouse destination = task.getDestinationWarehouse();

        Double destLat = destination != null ? destination.getLatitude() : task.getDeliveryLatitude();
        Double destLng = destination != null ? destination.getLongitude() : task.getDeliveryLongitude();
        String destName = destination != null
                ? destination.getName()
                : (task.getClientName() != null ? "Client: " + task.getClientName() : "Client");

        return new TransportTaskResponse(
                task.getId(),
                task.getCompany().getId(),
                task.getOperation() != null ? task.getOperation().getId() : null,
                task.getTaskType(),
                primaryProduct.getId(),
                primaryProduct.getName(),
                primaryProduct.getReference(),
                task.getSourceWarehouse().getId(),
                task.getSourceWarehouse().getName(),
                task.getSourceWarehouse().getLatitude(),
                task.getSourceWarehouse().getLongitude(),
                destination != null ? destination.getId() : null,
                destName,
                destLat,
                destLng,
                task.getClientName(),
                task.getDeliveryMapsUrl(),
                task.getDeliveryLatitude(),
                task.getDeliveryLongitude(),
                task.getQuantity(),
                task.getReason(),
                task.getStatus(),
                task.getCreatedBy().getId(),
                task.getCreatedBy().getFirstName() + " " + task.getCreatedBy().getLastName(),
                task.getAssignedUser() != null ? task.getAssignedUser().getId() : null,
                task.getAssignedUser() != null
                        ? task.getAssignedUser().getFirstName() + " " + task.getAssignedUser().getLastName()
                        : null,
                task.getStockMovement() != null ? task.getStockMovement().getId() : null,
                items.stream().map(TransportTaskMapper::toItemResponse).toList(),
                task.getAssignedAt(),
                task.getCompletedAt(),
                task.getCancellationReason(),
                task.getCancelledAt(),
                task.getCancelledBy() != null
                        ? task.getCancelledBy().getFirstName() + " " + task.getCancelledBy().getLastName()
                        : null,
                task.getCreatedAt());
    }

    public static TransportTaskItemResponse toItemResponse(TransportTaskItem item) {
        return new TransportTaskItemResponse(
                item.getId(),
                item.getProduct().getId(),
                item.getProduct().getName(),
                item.getProduct().getReference(),
                item.getQuantity(),
                item.getStockMovement() != null ? item.getStockMovement().getId() : null);
    }
}
