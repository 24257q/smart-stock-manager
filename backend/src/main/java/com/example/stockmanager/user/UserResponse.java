package com.example.stockmanager.user;

import java.time.LocalDateTime;

public record UserResponse(
        Long id,
        Long companyId,
        String companyName,
        String email,
        String firstName,
        String lastName,
        Role role,
        Boolean active,
        LocalDateTime createdAt,
        LocalDateTime updatedAt
) {
}
