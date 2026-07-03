package com.example.stockmanager.stock;

import com.example.stockmanager.config.AbstractIntegrationTest;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicInteger;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class StockConcurrencyIntegrationTest extends AbstractIntegrationTest {

    private static final String PASSWORD = "password123";

    private String token;
    private Long productId;
    private Long warehouseId;

    @BeforeEach
    void setUpStock() throws Exception {
        registerBootstrapSuperAdmin("super@concurrency.test", PASSWORD);
        token = registerCompanyUser("admin@concurrency-co.com", PASSWORD, "Admin", "Co", "Concurrency Co");

        Long categoryId = createCategory(token, "Electronics");
        warehouseId = createWarehouse(token, "Main WH");
        productId = createProduct(token, categoryId, "Concurrent Product", "REF-CONC");

        mockMvc.perform(post("/api/movements/in")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"productId":%d,"destinationWarehouseId":%d,"quantity":10,"reason":"Initial"}
                                """.formatted(productId, warehouseId)))
                .andExpect(status().isOk());
    }

    @Test
    void concurrentOutMovementsDoNotAllowNegativeStock() throws Exception {
        int threadCount = 2;
        ExecutorService executor = Executors.newFixedThreadPool(threadCount);
        CountDownLatch ready = new CountDownLatch(threadCount);
        CountDownLatch start = new CountDownLatch(1);

        AtomicInteger successCount = new AtomicInteger();
        AtomicInteger failureCount = new AtomicInteger();
        List<Future<?>> futures = new ArrayList<>();

        for (int i = 0; i < threadCount; i++) {
            futures.add(executor.submit(() -> {
                ready.countDown();
                try {
                    start.await(5, TimeUnit.SECONDS);
                    int status = mockMvc.perform(post("/api/movements/out")
                                    .header("Authorization", bearerToken(token))
                                    .contentType(MediaType.APPLICATION_JSON)
                                    .content("""
                                            {"productId":%d,"sourceWarehouseId":%d,"quantity":8,"reason":"Concurrent OUT"}
                                            """.formatted(productId, warehouseId)))
                            .andReturn()
                            .getResponse()
                            .getStatus();
                    if (status == 200) {
                        successCount.incrementAndGet();
                    } else {
                        failureCount.incrementAndGet();
                    }
                } catch (Exception e) {
                    failureCount.incrementAndGet();
                }
            }));
        }

        ready.await(5, TimeUnit.SECONDS);
        start.countDown();

        for (Future<?> future : futures) {
            future.get(10, TimeUnit.SECONDS);
        }
        executor.shutdown();
        executor.awaitTermination(10, TimeUnit.SECONDS);

        assertThat(successCount.get()).isEqualTo(1);
        assertThat(failureCount.get()).isEqualTo(1);

        String stockJson = mockMvc.perform(get("/api/stocks/product/" + productId)
                        .header("Authorization", bearerToken(token)))
                .andExpect(status().isOk())
                .andReturn()
                .getResponse()
                .getContentAsString();

        int finalQuantity = parseResponse(stockJson).path("data").get(0).path("quantity").asInt();
        assertThat(finalQuantity).isEqualTo(2);
        assertThat(finalQuantity).isGreaterThanOrEqualTo(0);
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
                        .content("{\"name\":\"" + name + "\",\"location\":\"Paris\"}"))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        return parseResponse(json).path("data").path("id").asLong();
    }

    private Long createProduct(String token, Long categoryId, String name, String ref) throws Exception {
        String json = mockMvc.perform(post("/api/products")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"categoryId":%d,"name":"%s","reference":"%s","minThreshold":10,"unit":"PIECE"}
                                """.formatted(categoryId, name, ref)))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        return parseResponse(json).path("data").path("id").asLong();
    }
}
