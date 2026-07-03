package com.example.stockmanager.security;

import com.example.stockmanager.config.AbstractIntegrationTest;
import com.example.stockmanager.user.Role;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class RoleSecurityIntegrationTest extends AbstractIntegrationTest {

    private static final String PASSWORD = "password123";

    private String superAdminToken;
    private String companyAdminToken;
    private String auditorToken;
    private String inventoryToken;
    private String stockManagerToken;
    private Long categoryId;
    private Long warehouseId;
    private Long companyId;

    @BeforeEach
    void setUpRoles() throws Exception {
        superAdminToken = registerBootstrapSuperAdmin("super@roles.test", PASSWORD);
        companyAdminToken = registerCompanyUser("admin@roles-co.com", PASSWORD, "Admin", "Co", "Roles Co");

        String meJson = mockMvc.perform(get("/api/auth/me")
                        .header("Authorization", bearerToken(companyAdminToken)))
                .andReturn().getResponse().getContentAsString();
        companyId = parseResponse(meJson).path("data").path("companyId").asLong();

        auditorToken = createUserToken("auditor@roles-co.com", Role.AUDITOR);
        inventoryToken = createUserToken("inventory@roles-co.com", Role.INVENTORY_EMPLOYEE);
        stockManagerToken = createUserToken("stockmanager@roles-co.com", Role.STOCK_MANAGER);

        categoryId = createCategory(companyAdminToken, "Electronics");
        warehouseId = createWarehouse(companyAdminToken, "Main WH");
    }

    @Test
    void auditorCanReadProducts() throws Exception {
        mockMvc.perform(get("/api/products")
                        .header("Authorization", bearerToken(auditorToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true));
    }

    @Test
    void auditorCannotCreateProduct() throws Exception {
        mockMvc.perform(post("/api/products")
                        .header("Authorization", bearerToken(auditorToken))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(productJson(categoryId, "Blocked", "REF-BLOCK")))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.success").value(false));
    }

    @Test
    void auditorCannotCreateMovementIn() throws Exception {
        Long productId = createProduct(stockManagerToken, categoryId, "Auditor Test", "REF-AUD");

        mockMvc.perform(post("/api/movements/in")
                        .header("Authorization", bearerToken(auditorToken))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(movementInJson(productId, warehouseId, 5)))
                .andExpect(status().isForbidden());
    }

    @Test
    void inventoryEmployeeCanReadStocks() throws Exception {
        mockMvc.perform(get("/api/stocks")
                        .header("Authorization", bearerToken(inventoryToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true));
    }

    @Test
    void inventoryEmployeeCanCreateIn() throws Exception {
        Long productId = createProduct(stockManagerToken, categoryId, "Inventory IN", "REF-INV");

        mockMvc.perform(post("/api/movements/in")
                        .header("Authorization", bearerToken(inventoryToken))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(movementInJson(productId, warehouseId, 10)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true));
    }

    @Test
    void inventoryEmployeeCannotCreateAdjustment() throws Exception {
        Long productId = createProduct(stockManagerToken, categoryId, "Adj Test", "REF-ADJ");

        mockMvc.perform(post("/api/movements/adjustment")
                        .header("Authorization", bearerToken(inventoryToken))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "productId": %d,
                                  "warehouseId": %d,
                                  "newQuantity": 100,
                                  "reason": "Should fail"
                                }
                                """.formatted(productId, warehouseId)))
                .andExpect(status().isForbidden());
    }

    @Test
    void stockManagerCanCreateProduct() throws Exception {
        mockMvc.perform(post("/api/products")
                        .header("Authorization", bearerToken(stockManagerToken))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(productJson(categoryId, "SM Product", "REF-SM")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true));
    }

    @Test
    void stockManagerCanCreateAdjustment() throws Exception {
        Long productId = createProduct(stockManagerToken, categoryId, "SM Adj", "REF-SM-ADJ");
        recordIn(stockManagerToken, productId, warehouseId, 20);

        mockMvc.perform(post("/api/movements/adjustment")
                        .header("Authorization", bearerToken(stockManagerToken))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "productId": %d,
                                  "warehouseId": %d,
                                  "newQuantity": 15,
                                  "reason": "Inventory correction"
                                }
                                """.formatted(productId, warehouseId)))
                .andExpect(status().isOk());
    }

    @Test
    void companyAdminCanManageUsersOfOwnCompany() throws Exception {
        mockMvc.perform(get("/api/users")
                        .header("Authorization", bearerToken(companyAdminToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true));
    }

    @Test
    void companyAdminCannotCreateSuperAdmin() throws Exception {
        mockMvc.perform(post("/api/users")
                        .header("Authorization", bearerToken(companyAdminToken))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "email": "fake-super@test.com",
                                  "password": "password123",
                                  "firstName": "Fake",
                                  "lastName": "Super",
                                  "role": "SUPER_ADMIN",
                                  "companyId": %d
                                }
                                """.formatted(companyId)))
                .andExpect(status().isForbidden());
    }

    @Test
    void superAdminCanAccessCompanies() throws Exception {
        mockMvc.perform(get("/api/companies")
                        .header("Authorization", bearerToken(superAdminToken)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true));
    }

    private String createUserToken(String email, Role role) throws Exception {
        mockMvc.perform(post("/api/users")
                        .header("Authorization", bearerToken(companyAdminToken))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "email": "%s",
                                  "password": "password123",
                                  "firstName": "Test",
                                  "lastName": "User",
                                  "role": "%s",
                                  "companyId": %d,
                                  "active": true
                                }
                                """.formatted(email, role.name(), companyId)))
                .andExpect(status().isOk());
        return login(email, "password123");
    }

    private Long createCategory(String token, String name) throws Exception {
        ResultActions result = mockMvc.perform(post("/api/categories")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"name\":\"" + name + "\",\"description\":\"Test\"}"))
                .andExpect(status().isOk());
        return parseResponse(result.andReturn().getResponse().getContentAsString())
                .path("data").path("id").asLong();
    }

    private Long createWarehouse(String token, String name) throws Exception {
        ResultActions result = mockMvc.perform(post("/api/warehouses")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"name\":\"" + name + "\",\"location\":\"Paris\",\"active\":true}"))
                .andExpect(status().isOk());
        return parseResponse(result.andReturn().getResponse().getContentAsString())
                .path("data").path("id").asLong();
    }

    private Long createProduct(String token, Long categoryId, String name, String ref) throws Exception {
        ResultActions result = mockMvc.perform(post("/api/products")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(productJson(categoryId, name, ref)))
                .andExpect(status().isOk());
        return parseResponse(result.andReturn().getResponse().getContentAsString())
                .path("data").path("id").asLong();
    }

    private void recordIn(String token, Long productId, Long warehouseId, int quantity) throws Exception {
        mockMvc.perform(post("/api/movements/in")
                        .header("Authorization", bearerToken(token))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(movementInJson(productId, warehouseId, quantity)))
                .andExpect(status().isOk());
    }

    private String productJson(Long categoryId, String name, String reference) {
        return """
                {
                  "categoryId": %d,
                  "name": "%s",
                  "reference": "%s",
                  "price": 9.99,
                  "minThreshold": 10,
                  "unit": "PIECE"
                }
                """.formatted(categoryId, name, reference);
    }

    private String movementInJson(Long productId, Long warehouseId, int quantity) {
        return """
                {
                  "productId": %d,
                  "destinationWarehouseId": %d,
                  "quantity": %d,
                  "reason": "Test"
                }
                """.formatted(productId, warehouseId, quantity);
    }
}
