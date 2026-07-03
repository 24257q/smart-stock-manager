package com.example.stockmanager.product;

import java.util.List;

public record ProductBarcodeResponse(
        ProductResponse product,
        List<ProductStockResponse> stocks
) {
}
