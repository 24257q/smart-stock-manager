package com.example.stockmanager.operation;

import com.example.stockmanager.common.ApiResponse;
import com.example.stockmanager.config.OpenApiConfig;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/operations")
@Tag(name = "Stock Operations", description = "Batch stock IN, OUT and TRANSFER operations")
@SecurityRequirement(name = OpenApiConfig.BEARER_AUTH)
public class StockOperationController {

    private final StockOperationService stockOperationService;

    public StockOperationController(StockOperationService stockOperationService) {
        this.stockOperationService = stockOperationService;
    }

    @PostMapping("/batch/in")
    @Operation(summary = "Batch stock IN with multiple products")
    public ApiResponse<StockOperationResponse> batchIn(@Valid @RequestBody BatchInRequest request) {
        return ApiResponse.success("Batch stock input created", stockOperationService.batchIn(request));
    }

    @PostMapping("/batch/out")
    @Operation(summary = "Batch stock OUT with optional client delivery")
    public ApiResponse<StockOperationResponse> batchOut(@Valid @RequestBody BatchOutRequest request) {
        return ApiResponse.success("Batch stock output created", stockOperationService.batchOut(request));
    }

    @PostMapping("/batch/transfer")
    @Operation(summary = "Batch stock transfer with optional transporter")
    public ApiResponse<StockOperationResponse> batchTransfer(@Valid @RequestBody BatchTransferRequest request) {
        return ApiResponse.success("Batch stock transfer created", stockOperationService.batchTransfer(request));
    }
}
