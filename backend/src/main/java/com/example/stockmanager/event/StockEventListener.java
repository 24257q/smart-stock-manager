package com.example.stockmanager.event;

import com.example.stockmanager.alert.AlertService;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

@Component
public class StockEventListener {

    private final AlertService alertService;

    public StockEventListener(AlertService alertService) {
        this.alertService = alertService;
    }

    @EventListener
    public void onStockLevelCheckRequested(StockLevelCheckRequestedEvent event) {
        alertService.checkAndCreateLowStockAlert(event.productId(), event.warehouseId());
    }
}
