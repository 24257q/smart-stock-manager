package com.example.stockmanager.event;

public record StockLevelCheckRequestedEvent(Long productId, Long warehouseId) {
}
