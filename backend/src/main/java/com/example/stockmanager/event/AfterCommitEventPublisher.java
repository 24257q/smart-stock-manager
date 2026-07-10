package com.example.stockmanager.event;

import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import java.util.function.Supplier;

/**
 * Publishes domain events after the current transaction commits so listeners
 * can safely write audit logs and notifications in their own transactions.
 */
@Component
public class AfterCommitEventPublisher {

    private final ApplicationEventPublisher eventPublisher;

    public AfterCommitEventPublisher(ApplicationEventPublisher eventPublisher) {
        this.eventPublisher = eventPublisher;
    }

    public void publish(Object event) {
        publishAfterCommit(() -> event);
    }

    /**
     * Defers event construction until after commit so generated IDs are available.
     */
    public void publishAfterCommit(Supplier<Object> eventSupplier) {
        if (TransactionSynchronizationManager.isActualTransactionActive()) {
            TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
                @Override
                public void afterCommit() {
                    eventPublisher.publishEvent(eventSupplier.get());
                }
            });
            return;
        }
        eventPublisher.publishEvent(eventSupplier.get());
    }
}
