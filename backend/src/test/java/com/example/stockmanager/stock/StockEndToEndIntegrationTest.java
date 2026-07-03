package com.example.stockmanager.stock;

import com.example.stockmanager.config.AbstractIntegrationTest;
import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class StockEndToEndIntegrationTest extends AbstractIntegrationTest {

    private static final String PASSWORD = "password123";

    @Test
    void completeStockScenario() throws Exception {
        registerBootstrapSuperAdmin("super@e2e.test", PASSWORD);
        registerCompanyUser("admin@e2e-co.com", PASSWORD, "Admin", "E2E", "E2E Company");
        String token = login("admin@e2e-co.com", PASSWORD);

        Long categoryId = createCategory(token, "Electronics");
        Long warehouse1 = createWarehouse(token, "Warehouse 1");
        Long warehouse2 = createWarehouse(token, "Warehouse 2");
        Long productId = createProduct(token, categoryId, "Cable USB-C", "USB-C-001", 10);

        mockMvc.perform(post("/api/movements/in")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(movementInJson(productId, warehouse1, 50)))
                .andExpect(status().isOk());

        mockMvc.perform(post("/api/movements/out")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(movementOutJson(productId, warehouse1, 45)))
                .andExpect(status().isOk());

        mockMvc.perform(get("/api/stocks/product/" + productId)
                        .header("Authorization", bearerToken(token)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data[0].quantity").value(5))
                .andExpect(jsonPath("$.data[0].lowStock").value(true));

        String alertsJson = mockMvc.perform(get("/api/alerts/unread")
                        .header("Authorization", bearerToken(token)))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();

        JsonNode alerts = parseResponse(alertsJson).path("data");
        assertThat(alerts.size()).isEqualTo(1);
        assertThat(alerts.get(0).path("type").asText()).isEqualTo("LOW_STOCK");

        mockMvc.perform(post("/api/movements/out")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(movementOutJson(productId, warehouse1, 1)))
                .andExpect(status().isOk());

        String alertsAfterSecondOut = mockMvc.perform(get("/api/alerts/unread")
                        .header("Authorization", bearerToken(token)))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        assertThat(parseResponse(alertsAfterSecondOut).path("data").size()).isEqualTo(1);

        mockMvc.perform(post("/api/movements/transfer")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "productId": %d,
                                  "sourceWarehouseId": %d,
                                  "destinationWarehouseId": %d,
                                  "quantity": 2,
                                  "reason": "Transfer to secondary"
                                }
                                """.formatted(productId, warehouse1, warehouse2)))
                .andExpect(status().isOk());

        String historyJson = mockMvc.perform(get("/api/movements/history")
                        .header("Authorization", bearerToken(token))
                        .param("productId", productId.toString()))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();

        JsonNode history = parseResponse(historyJson).path("data");
        assertThat(history.size()).isEqualTo(4);
        assertThat(history.findValuesAsText("type"))
                .containsExactlyInAnyOrder("IN", "OUT", "OUT", "TRANSFER");

        mockMvc.perform(get("/api/forecasts/products/" + productId)
                        .header("Authorization", bearerToken(token)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.status").value("CRITICAL"))
                .andExpect(jsonPath("$.data.currentStock").value(4));
    }

    private Long createCategory(String token, String name) throws Exception {
        String json = mockMvc.perform(post("/api/categories")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"name\":\"" + name + "\",\"description\":\"E2E\"}"))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        return parseResponse(json).path("data").path("id").asLong();
    }

    private Long createWarehouse(String token, String name) throws Exception {
        String json = mockMvc.perform(post("/api/warehouses")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"name\":\"" + name + "\",\"location\":\"Paris\",\"active\":true}"))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        return parseResponse(json).path("data").path("id").asLong();
    }

    private Long createProduct(String token, Long categoryId, String name, String ref, int minThreshold) throws Exception {
        String json = mockMvc.perform(post("/api/products")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "categoryId": %d,
                                  "name": "%s",
                                  "reference": "%s",
                                  "price": 9.99,
                                  "minThreshold": %d,
                                  "unit": "PIECE"
                                }
                                """.formatted(categoryId, name, ref, minThreshold)))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        return parseResponse(json).path("data").path("id").asLong();
    }

    private String movementInJson(Long productId, Long warehouseId, int quantity) {
        return """
                {"productId":%d,"destinationWarehouseId":%d,"quantity":%d,"reason":"Initial stock"}
                """.formatted(productId, warehouseId, quantity);
    }

    private String movementOutJson(Long productId, Long warehouseId, int quantity) {
        return """
                {"productId":%d,"sourceWarehouseId":%d,"quantity":%d,"reason":"Sale"}
                """.formatted(productId, warehouseId, quantity);
    }
}
