package com.example.stockmanager.product;

public final class ProductMapper {

    private ProductMapper() {
    }

    public static ProductResponse toResponse(Product product) {
        return new ProductResponse(
                product.getId(),
                product.getCompany().getId(),
                product.getCategory().getId(),
                product.getCategory().getName(),
                product.getName(),
                product.getReference(),
                product.getBarcode(),
                product.getQrCode(),
                product.getPrice(),
                product.getMinThreshold(),
                product.getUnit(),
                product.getDescription(),
                product.getActive(),
                product.getCreatedAt(),
                product.getUpdatedAt()
        );
    }
}
