package com.example.stockmanager.stock;

import com.example.stockmanager.common.ApiResponse;
import com.example.stockmanager.config.OpenApiConfig;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/stocks")
@Tag(name = "Stocks", description = "Stock levels per product and warehouse")
@SecurityRequirement(name = OpenApiConfig.BEARER_AUTH)
public class StockController {

    private final StockService stockService;

    public StockController(StockService stockService) {
        this.stockService = stockService;
    }

    @GetMapping
    @Operation(summary = "List all stocks for current company")
    public ApiResponse<List<StockResponse>> findAll(@RequestParam(required = false) Long companyId) {
        return ApiResponse.success(stockService.findAll(companyId));
    }

    @GetMapping("/low")
    @Operation(summary = "List low stock items", description = "Returns stocks where quantity <= product.minThreshold")
    public ApiResponse<List<StockResponse>> findLowStocks(@RequestParam(required = false) Long companyId) {
        return ApiResponse.success(stockService.findLowStocks(companyId));
    }

    @GetMapping("/product/{productId}")
    @Operation(summary = "Stock levels for a product across warehouses")
    public ApiResponse<List<StockResponse>> findByProduct(@PathVariable Long productId) {
        return ApiResponse.success(stockService.findByProduct(productId));
    }

    @GetMapping("/warehouse/{warehouseId}")
    @Operation(summary = "Stock levels in a warehouse")
    public ApiResponse<List<StockResponse>> findByWarehouse(@PathVariable Long warehouseId) {
        return ApiResponse.success(stockService.findByWarehouse(warehouseId));
    }
}
