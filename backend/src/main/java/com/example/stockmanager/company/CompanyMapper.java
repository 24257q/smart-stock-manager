package com.example.stockmanager.company;

public final class CompanyMapper {

    private CompanyMapper() {
    }

    public static CompanyResponse toResponse(Company company) {
        return new CompanyResponse(
                company.getId(),
                company.getName(),
                company.getEmail(),
                company.getPhone(),
                company.getAddress(),
                company.getActive(),
                company.getCreatedAt(),
                company.getUpdatedAt()
        );
    }
}
