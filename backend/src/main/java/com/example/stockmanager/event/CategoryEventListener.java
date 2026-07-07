package com.example.stockmanager.event;

import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

@Component
public class CategoryEventListener {

    private final DomainEventProcessor domainEventProcessor;

    public CategoryEventListener(DomainEventProcessor domainEventProcessor) {
        this.domainEventProcessor = domainEventProcessor;
    }

    @EventListener
    public void onCategoryChanged(CategoryChangedEvent event) {
        domainEventProcessor.handleCategoryChanged(event);
    }
}
