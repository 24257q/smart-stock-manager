package com.example.stockmanager.operation;

import org.springframework.data.jpa.repository.JpaRepository;

public interface StockOperationRepository extends JpaRepository<StockOperation, Long> {
}
