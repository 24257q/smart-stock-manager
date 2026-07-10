package com.example.stockmanager.transport;

import com.example.stockmanager.operation.OperationLineRequest;
import com.example.stockmanager.operation.StockOperation;

import java.util.List;

public record TransportTaskBatchRequest(
        Long sourceWarehouseId,
        Long destinationWarehouseId,
        List<OperationLineRequest> lines,
        String reason) {
}
