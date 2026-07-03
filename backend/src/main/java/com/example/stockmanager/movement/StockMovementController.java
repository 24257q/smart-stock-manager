package com.example.stockmanager.movement;

import com.example.stockmanager.common.ApiResponse;
import com.example.stockmanager.config.OpenApiConfig;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.util.List;

@RestController
@RequestMapping("/api/movements")
@Tag(name = "Stock Movements", description = "Stock IN, OUT, TRANSFER and ADJUSTMENT operations")
@SecurityRequirement(name = OpenApiConfig.BEARER_AUTH)
public class StockMovementController {

    private final StockMovementService stockMovementService;

    public StockMovementController(StockMovementService stockMovementService) {
        this.stockMovementService = stockMovementService;
    }

    @PostMapping("/in")
    @Operation(summary = "Record stock IN", description = "Increases stock in destination warehouse. Creates stock if absent.")
    @ApiResponses({
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "200", description = "Movement recorded"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "400", description = "Validation error"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "403", description = "Insufficient permissions")
    })
    public ApiResponse<StockMovementResponse> recordIn(@Valid @RequestBody InMovementRequest request) {
        return ApiResponse.success("Stock movement created successfully",
                stockMovementService.recordIn(request));
    }

    @PostMapping("/out")
    @Operation(summary = "Record stock OUT", description = "Decreases stock. Fails if insufficient quantity.")
    @ApiResponses({
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "200", description = "Movement recorded"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "400", description = "Insufficient stock")
    })
    public ApiResponse<StockMovementResponse> recordOut(@Valid @RequestBody OutMovementRequest request) {
        return ApiResponse.success("Stock movement created successfully",
                stockMovementService.recordOut(request));
    }

    @PostMapping("/transfer")
    @Operation(summary = "Transfer stock between warehouses")
    public ApiResponse<StockMovementResponse> recordTransfer(@Valid @RequestBody TransferMovementRequest request) {
        return ApiResponse.success("Stock movement created successfully",
                stockMovementService.recordTransfer(request));
    }

    @PostMapping("/adjustment")
    @Operation(summary = "Adjust stock quantity", description = "Reserved for SUPER_ADMIN, COMPANY_ADMIN and STOCK_MANAGER.")
    public ApiResponse<StockMovementResponse> recordAdjustment(@Valid @RequestBody AdjustmentMovementRequest request) {
        return ApiResponse.success("Stock movement created successfully",
                stockMovementService.recordAdjustment(request));
    }

    @GetMapping("/history")
    @Operation(summary = "Movement history", description = "Filterable by product, warehouse, type, user and date range.")
    public ApiResponse<List<StockMovementResponse>> getHistory(
            @RequestParam(required = false) Long companyId,
            @RequestParam(required = false) Long productId,
            @RequestParam(required = false) Long warehouseId,
            @RequestParam(required = false) MovementType type,
            @RequestParam(required = false) Long userId,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate) {
        return ApiResponse.success(stockMovementService.getHistory(
                companyId, productId, warehouseId, type, userId, startDate, endDate));
    }
}
