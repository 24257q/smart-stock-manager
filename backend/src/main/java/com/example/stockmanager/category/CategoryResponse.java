package com.example.stockmanager.category;

import java.time.LocalDateTime;

public record CategoryResponse(
        Long id,
        Long companyId,
        String name,
        String description,
        Boolean active,
        LocalDateTime createdAt,
        LocalDateTime updatedAt
) {
}
