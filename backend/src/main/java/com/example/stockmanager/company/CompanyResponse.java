package com.example.stockmanager.company;

import java.time.LocalDateTime;

public record CompanyResponse(
        Long id,
        String name,
        String email,
        String phone,
        String address,
        Boolean active,
        LocalDateTime createdAt,
        LocalDateTime updatedAt
) {
}
