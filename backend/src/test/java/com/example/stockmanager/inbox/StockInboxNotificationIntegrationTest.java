package com.example.stockmanager.inbox;

import com.example.stockmanager.config.AbstractIntegrationTest;
import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class StockInboxNotificationIntegrationTest extends AbstractIntegrationTest {

    private static final String PASSWORD = "password123";

    @Test
    void lowStockAndOutOfStockAppearInInboxWithUnreadCount() throws Exception {
        registerBootstrapSuperAdmin("super@inbox.test", PASSWORD);
        registerCompanyUser("admin@inbox-co.com", PASSWORD, "Admin", "Inbox", "Inbox Co");
        String token = login("admin@inbox-co.com", PASSWORD);

        Long categoryId = createCategory(token, "Parts");
        Long warehouseId = createWarehouse(token, "Main");
        Long productId = createProduct(token, categoryId, "Filter", "FLT-001", 10);

        mockMvc.perform(post("/api/movements/in")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(movementInJson(productId, warehouseId, 50)))
                .andExpect(status().isOk());

        mockMvc.perform(post("/api/movements/out")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(movementOutJson(productId, warehouseId, 45)))
                .andExpect(status().isOk());

        String inboxJson = mockMvc.perform(get("/api/inbox/unread")
                        .header("Authorization", bearerToken(token)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data").isArray())
                .andReturn().getResponse().getContentAsString();

        JsonNode inbox = parseResponse(inboxJson).path("data");
        assertThat(inbox.size()).isGreaterThanOrEqualTo(1);
        assertThat(inbox.get(0).path("type").asText()).isEqualTo("LOW_STOCK");
        assertThat(inbox.get(0).path("productName").asText()).isEqualTo("Filter");
        assertThat(inbox.get(0).path("warehouseName").asText()).isNotBlank();

        mockMvc.perform(get("/api/inbox/unread/count")
                        .header("Authorization", bearerToken(token)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.count").value(1));

        mockMvc.perform(post("/api/movements/out")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(movementOutJson(productId, warehouseId, 5)))
                .andExpect(status().isOk());

        String inboxAfterStockout = mockMvc.perform(get("/api/inbox/unread")
                        .header("Authorization", bearerToken(token)))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();

        JsonNode stockoutInbox = parseResponse(inboxAfterStockout).path("data");
        assertThat(stockoutInbox.size()).isEqualTo(1);
        assertThat(stockoutInbox.get(0).path("type").asText()).isEqualTo("OUT_OF_STOCK");
    }

    private Long createCategory(String token, String name) throws Exception {
        String json = mockMvc.perform(post("/api/categories")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"name\":\"" + name + "\"}"))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        return parseResponse(json).path("data").path("id").asLong();
    }

    private Long createWarehouse(String token, String name) throws Exception {
        String json = mockMvc.perform(post("/api/warehouses")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"name":"%s","address":"1 Test St","city":"Paris","country":"FR"}
                                """.formatted(name)))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        return parseResponse(json).path("data").path("id").asLong();
    }

    private Long createProduct(String token, Long categoryId, String name, String ref, int minThreshold)
            throws Exception {
        String json = mockMvc.perform(post("/api/products")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "categoryId": %d,
                                  "name": "%s",
                                  "reference": "%s",
                                  "price": 12.5,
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
                {"productId":%d,"warehouseId":%d,"quantity":%d,"reason":"Test in"}
                """.formatted(productId, warehouseId, quantity);
    }

    private String movementOutJson(Long productId, Long warehouseId, int quantity) {
        return """
                {"productId":%d,"warehouseId":%d,"quantity":%d,"reason":"Test out"}
                """.formatted(productId, warehouseId, quantity);
    }
}
