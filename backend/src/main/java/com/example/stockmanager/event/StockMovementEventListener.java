package com.example.stockmanager.event;

import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

@Component
public class StockMovementEventListener {

    private final DomainEventProcessor domainEventProcessor;

    public StockMovementEventListener(DomainEventProcessor domainEventProcessor) {
        this.domainEventProcessor = domainEventProcessor;
    }

    @EventListener
    public void onStockMovementCompleted(StockMovementCompletedEvent event) {
        domainEventProcessor.handleStockMovementCompleted(event);
    }
}
