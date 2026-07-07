package com.example.stockmanager.event;

import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

@Component
public class AlertEventListener {

    private final DomainEventProcessor domainEventProcessor;

    public AlertEventListener(DomainEventProcessor domainEventProcessor) {
        this.domainEventProcessor = domainEventProcessor;
    }

    @EventListener
    public void onAlertCreated(AlertCreatedEvent event) {
        domainEventProcessor.handleAlertCreated(event);
    }

    @EventListener
    public void onAlertRead(AlertReadEvent event) {
        domainEventProcessor.handleAlertRead(event);
    }
}
