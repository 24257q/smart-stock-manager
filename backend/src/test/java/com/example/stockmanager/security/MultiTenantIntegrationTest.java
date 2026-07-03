package com.example.stockmanager.security;

import com.example.stockmanager.config.AbstractIntegrationTest;
import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class MultiTenantIntegrationTest extends AbstractIntegrationTest {

    private static final String PASSWORD = "password123";

    private String tokenA;
    private String tokenB;
    private Long categoryIdA;
    private Long productIdA;
    private Long productIdB;
    private Long warehouseIdA;

    @BeforeEach
    void setUpTenants() throws Exception {
        registerBootstrapSuperAdmin("super@tenant.test", PASSWORD);

        tokenA = registerCompanyUser("admin@companya.com", PASSWORD, "Admin", "A", "Company A");
        tokenB = registerCompanyUser("admin@companyb.com", PASSWORD, "Admin", "B", "Company B");

        categoryIdA = createCategory(tokenA, "Cat A");
        Long categoryIdB = createCategory(tokenB, "Cat B");

        productIdA = createProduct(tokenA, categoryIdA, "Product A", "REF-A", "BARCODE-A");
        productIdB = createProduct(tokenB, categoryIdB, "Product B", "REF-B", "BARCODE-B");

        warehouseIdA = createWarehouse(tokenA, "Warehouse A");
        createWarehouse(tokenB, "Warehouse B");
    }

    @Test
    void userASeesOnlyOwnProducts() throws Exception {
        mockMvc.perform(get("/api/products")
                        .header("Authorization", bearerToken(tokenA)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.length()").value(1))
                .andExpect(jsonPath("$.data[0].name").value("Product A"));
    }

    @Test
    void userACannotAccessProductBById() throws Exception {
        mockMvc.perform(get("/api/products/" + productIdB)
                        .header("Authorization", bearerToken(tokenA)))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.success").value(false));
    }

    @Test
    void userACannotUpdateProductB() throws Exception {
        String body = productJson(categoryIdA, "Hacked", "REF-HACK", null);

        mockMvc.perform(put("/api/products/" + productIdB)
                        .header("Authorization", bearerToken(tokenA))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isNotFound());
    }

    @Test
    void userACannotDeleteProductB() throws Exception {
        mockMvc.perform(delete("/api/products/" + productIdB)
                        .header("Authorization", bearerToken(tokenA)))
                .andExpect(status().isNotFound());
    }

    @Test
    void userBDoesNotSeeProductA() throws Exception {
        mockMvc.perform(get("/api/products")
                        .header("Authorization", bearerToken(tokenB)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.length()").value(1))
                .andExpect(jsonPath("$.data[0].name").value("Product B"));
    }

    @Test
    void barcodeDoesNotReturnOtherCompanyProduct() throws Exception {
        mockMvc.perform(get("/api/products/barcode/BARCODE-B")
                        .header("Authorization", bearerToken(tokenA)))
                .andExpect(status().isNotFound());
    }

    @Test
    void movementHistoryIsFilteredByCompany() throws Exception {
        recordIn(tokenA, productIdA, warehouseIdA, 20);
        recordIn(tokenB, productIdB, createWarehouse(tokenB, "WH B2"), 30);

        String historyA = mockMvc.perform(get("/api/movements/history")
                        .header("Authorization", bearerToken(tokenA)))
                .andExpect(status().isOk())
                .andReturn()
                .getResponse()
                .getContentAsString();

        JsonNode dataA = parseResponse(historyA).path("data");
        assertThat(dataA.size()).isEqualTo(1);
        assertThat(dataA.get(0).path("productName").asText()).isEqualTo("Product A");

        String historyB = mockMvc.perform(get("/api/movements/history")
                        .header("Authorization", bearerToken(tokenB)))
                .andExpect(status().isOk())
                .andReturn()
                .getResponse()
                .getContentAsString();

        JsonNode dataB = parseResponse(historyB).path("data");
        assertThat(dataB.size()).isEqualTo(1);
        assertThat(dataB.get(0).path("productName").asText()).isEqualTo("Product B");
    }

    private Long createCategory(String token, String name) throws Exception {
        ResultActions result = mockMvc.perform(post("/api/categories")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"name":"%s","description":"Test category"}
                                """.formatted(name)))
                .andExpect(status().isOk());
        return parseResponse(result.andReturn().getResponse().getContentAsString())
                .path("data").path("id").asLong();
    }

    private Long createProduct(String token, Long categoryId, String name, String ref, String barcode) throws Exception {
        ResultActions result = mockMvc.perform(post("/api/products")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(productJson(categoryId, name, ref, barcode)))
                .andExpect(status().isOk());
        return parseResponse(result.andReturn().getResponse().getContentAsString())
                .path("data").path("id").asLong();
    }

    private Long createWarehouse(String token, String name) throws Exception {
        ResultActions result = mockMvc.perform(post("/api/warehouses")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"name":"%s","location":"Paris","active":true}
                                """.formatted(name)))
                .andExpect(status().isOk());
        return parseResponse(result.andReturn().getResponse().getContentAsString())
                .path("data").path("id").asLong();
    }

    private void recordIn(String token, Long productId, Long warehouseId, int quantity) throws Exception {
        mockMvc.perform(post("/api/movements/in")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "productId": %d,
                                  "destinationWarehouseId": %d,
                                  "quantity": %d,
                                  "reason": "Test IN"
                                }
                                """.formatted(productId, warehouseId, quantity)))
                .andExpect(status().isOk());
    }

    private String productJson(Long categoryId, String name, String reference, String barcode) {
        StringBuilder sb = new StringBuilder();
        sb.append("{\"categoryId\":").append(categoryId);
        sb.append(",\"name\":\"").append(name).append("\"");
        sb.append(",\"reference\":\"").append(reference).append("\"");
        sb.append(",\"price\":9.99,\"minThreshold\":10,\"unit\":\"PIECE\"");
        if (barcode != null) {
            sb.append(",\"barcode\":\"").append(barcode).append("\"");
        }
        sb.append("}");
        return sb.toString();
    }
}
