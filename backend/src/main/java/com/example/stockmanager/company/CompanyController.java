package com.example.stockmanager.company;

import com.example.stockmanager.common.ApiResponse;
import com.example.stockmanager.config.OpenApiConfig;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/companies")
@PreAuthorize("hasRole('SUPER_ADMIN')")
@Tag(name = "Companies", description = "Company management (SUPER_ADMIN only)")
@SecurityRequirement(name = OpenApiConfig.BEARER_AUTH)
public class CompanyController {

    private final CompanyService companyService;

    public CompanyController(CompanyService companyService) {
        this.companyService = companyService;
    }

    @GetMapping
    @Operation(summary = "List all companies")
    public ApiResponse<List<CompanyResponse>> findAll() {
        return ApiResponse.success(companyService.findAll());
    }

    @GetMapping("/{id}")
    @Operation(summary = "Get company by ID")
    public ApiResponse<CompanyResponse> findById(@PathVariable Long id) {
        return ApiResponse.success(companyService.findById(id));
    }

    @PostMapping
    @Operation(summary = "Create a company")
    public ApiResponse<CompanyResponse> create(@Valid @RequestBody CompanyRequest request) {
        return ApiResponse.success("Company created", companyService.create(request));
    }

    @PutMapping("/{id}")
    @Operation(summary = "Update a company")
    public ApiResponse<CompanyResponse> update(
            @PathVariable Long id,
            @Valid @RequestBody CompanyRequest request) {
        return ApiResponse.success("Company updated", companyService.update(id, request));
    }

    @DeleteMapping("/{id}")
    @Operation(summary = "Delete a company")
    public ApiResponse<Void> delete(@PathVariable Long id) {
        companyService.delete(id);
        return ApiResponse.success("Company deleted", null);
    }
}
