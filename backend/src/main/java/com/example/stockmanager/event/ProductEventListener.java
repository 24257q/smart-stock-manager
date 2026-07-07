package com.example.stockmanager.event;

import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

@Component
public class ProductEventListener {

    private final DomainEventProcessor domainEventProcessor;

    public ProductEventListener(DomainEventProcessor domainEventProcessor) {
        this.domainEventProcessor = domainEventProcessor;
    }

    @EventListener
    public void onProductAudit(ProductAuditEvent event) {
        domainEventProcessor.handleProductAudit(event);
    }
}
