package com.example.stockmanager.product;

import com.example.stockmanager.common.ApiResponse;
import com.example.stockmanager.config.OpenApiConfig;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/products")
@Tag(name = "Products", description = "Product catalog management")
@SecurityRequirement(name = OpenApiConfig.BEARER_AUTH)
public class ProductController {

    private final ProductService productService;

    public ProductController(ProductService productService) {
        this.productService = productService;
    }

    @GetMapping
    @Operation(summary = "List products", description = "Optional search filter. Scoped to current company.")
    public ApiResponse<List<ProductResponse>> findAll(
            @RequestParam(required = false) Long companyId,
            @RequestParam(required = false) String search) {
        return ApiResponse.success(productService.findAll(companyId, search));
    }

    @GetMapping("/{id}")
    @Operation(summary = "Get product by ID")
    public ApiResponse<ProductResponse> findById(@PathVariable Long id) {
        return ApiResponse.success(productService.findById(id));
    }

    @GetMapping("/barcode/{code}")
    @Operation(summary = "Find product by barcode", description = "Returns product with stock levels per warehouse.")
    public ApiResponse<ProductBarcodeResponse> findByBarcode(
            @PathVariable String code,
            @RequestParam(required = false) Long companyId) {
        return ApiResponse.success(productService.findByBarcode(code, companyId));
    }

    @PostMapping
    @Operation(summary = "Create a product")
    public ApiResponse<ProductResponse> create(
            @Valid @RequestBody ProductRequest request,
            @RequestParam(required = false) Long companyId) {
        return ApiResponse.success("Product created", productService.create(request, companyId));
    }

    @PutMapping("/{id}")
    @Operation(summary = "Update a product")
    public ApiResponse<ProductResponse> update(
            @PathVariable Long id,
            @Valid @RequestBody ProductRequest request) {
        return ApiResponse.success("Product updated", productService.update(id, request));
    }

    @DeleteMapping("/{id}")
    @Operation(summary = "Delete a product")
    public ApiResponse<Void> delete(@PathVariable Long id) {
        productService.delete(id);
        return ApiResponse.success("Product deleted", null);
    }
}
