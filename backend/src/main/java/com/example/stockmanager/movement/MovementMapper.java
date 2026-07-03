package com.example.stockmanager.movement;

public final class MovementMapper {

    private MovementMapper() {
    }

    public static StockMovementResponse toResponse(StockMovement movement) {
        return new StockMovementResponse(
                movement.getId(),
                movement.getCompany().getId(),
                movement.getProduct().getId(),
                movement.getProduct().getName(),
                movement.getProduct().getReference(),
                movement.getSourceWarehouse() != null ? movement.getSourceWarehouse().getId() : null,
                movement.getSourceWarehouse() != null ? movement.getSourceWarehouse().getName() : null,
                movement.getDestinationWarehouse() != null ? movement.getDestinationWarehouse().getId() : null,
                movement.getDestinationWarehouse() != null ? movement.getDestinationWarehouse().getName() : null,
                movement.getUser().getId(),
                movement.getUser().getFirstName() + " " + movement.getUser().getLastName(),
                movement.getType(),
                movement.getQuantity(),
                movement.getPreviousQuantity(),
                movement.getNewQuantity(),
                movement.getReason(),
                movement.getCreatedAt()
        );
    }
}
