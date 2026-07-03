package com.example.stockmanager.company;

import jakarta.validation.constraints.NotBlank;

public record CompanyRequest(
        @NotBlank String name,
        String email,
        String phone,
        String address,
        Boolean active
) {
}
