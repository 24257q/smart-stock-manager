package com.example.stockmanager.event;

import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalEventListener;

@Component
public class StockMovementEventListener {

    private final DomainEventProcessor domainEventProcessor;

    public StockMovementEventListener(DomainEventProcessor domainEventProcessor) {
        this.domainEventProcessor = domainEventProcessor;
    }

    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT, fallbackExecution = true)
    public void onStockMovementCompleted(StockMovementCompletedEvent event) {
        domainEventProcessor.handleStockMovementCompleted(event);
    }
}
