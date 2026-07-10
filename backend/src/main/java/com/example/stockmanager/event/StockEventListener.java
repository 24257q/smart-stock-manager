package com.example.stockmanager.event;

import com.example.stockmanager.alert.AlertService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalEventListener;

@Component
public class StockEventListener {

    private static final Logger log = LoggerFactory.getLogger(StockEventListener.class);

    private final AlertService alertService;

    public StockEventListener(AlertService alertService) {
        this.alertService = alertService;
    }

    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT, fallbackExecution = true)
    public void onStockLevelCheckRequested(StockLevelCheckRequestedEvent event) {
        log.info("Stock level check after commit for product {} warehouse {}",
                event.productId(), event.warehouseId());
        alertService.checkAndCreateLowStockAlert(event.productId(), event.warehouseId());
    }
}
