package com.example.stockmanager.warehouse;

import com.example.stockmanager.common.ApiResponse;
import com.example.stockmanager.config.OpenApiConfig;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/warehouses")
@Tag(name = "Warehouses", description = "Warehouse management")
@SecurityRequirement(name = OpenApiConfig.BEARER_AUTH)
public class WarehouseController {

    private final WarehouseService warehouseService;

    public WarehouseController(WarehouseService warehouseService) {
        this.warehouseService = warehouseService;
    }

    @GetMapping
    @Operation(summary = "List warehouses")
    public ApiResponse<List<WarehouseResponse>> findAll(@RequestParam(required = false) Long companyId) {
        return ApiResponse.success(warehouseService.findAll(companyId));
    }

    @GetMapping("/{id}")
    @Operation(summary = "Get warehouse by ID")
    public ApiResponse<WarehouseResponse> findById(@PathVariable Long id) {
        return ApiResponse.success(warehouseService.findById(id));
    }

    @PostMapping
    @Operation(summary = "Create a warehouse")
    public ApiResponse<WarehouseResponse> create(
            @Valid @RequestBody WarehouseRequest request,
            @RequestParam(required = false) Long companyId) {
        return ApiResponse.success("Warehouse created", warehouseService.create(request, companyId));
    }

    @PutMapping("/{id}")
    @Operation(summary = "Update a warehouse")
    public ApiResponse<WarehouseResponse> update(
            @PathVariable Long id,
            @Valid @RequestBody WarehouseRequest request) {
        return ApiResponse.success("Warehouse updated", warehouseService.update(id, request));
    }

    @DeleteMapping("/{id}")
    @Operation(summary = "Delete a warehouse")
    public ApiResponse<Void> delete(@PathVariable Long id) {
        warehouseService.delete(id);
        return ApiResponse.success("Warehouse deleted", null);
    }
}
