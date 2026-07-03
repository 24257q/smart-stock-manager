package com.example.stockmanager.auth;

import com.example.stockmanager.config.AbstractIntegrationTest;
import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class AuthIntegrationTest extends AbstractIntegrationTest {

    private static final String PASSWORD = "password123";

    @Test
    void registerFirstUserCreatesSuperAdmin() throws Exception {
        String body = """
                {
                  "email": "super@admin.com",
                  "password": "%s",
                  "firstName": "Super",
                  "lastName": "Admin"
                }
                """.formatted(PASSWORD);

        mockMvc.perform(post("/api/auth/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.user.role").value("SUPER_ADMIN"))
                .andExpect(jsonPath("$.data.accessToken").isNotEmpty());
    }

    @Test
    void loginReturnsJwt() throws Exception {
        registerBootstrapSuperAdmin("login@test.com", PASSWORD);

        String body = objectMapper.writeValueAsString(new LoginRequest("login@test.com", PASSWORD));

        mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.accessToken").isNotEmpty())
                .andExpect(jsonPath("$.data.tokenType").value("Bearer"));
    }

    @Test
    void meReturnsAuthenticatedUser() throws Exception {
        String token = registerBootstrapSuperAdmin("me@test.com", PASSWORD);

        mockMvc.perform(get("/api/auth/me")
                        .header("Authorization", bearerToken(token)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.email").value("me@test.com"))
                .andExpect(jsonPath("$.data.role").value("SUPER_ADMIN"));
    }

    @Test
    void loginWithWrongPasswordReturns401() throws Exception {
        registerBootstrapSuperAdmin("wrongpass@test.com", PASSWORD);

        String body = objectMapper.writeValueAsString(new LoginRequest("wrongpass@test.com", "wrong-password"));

        mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.success").value(false))
                .andExpect(jsonPath("$.message").value("Invalid email or password"));
    }

    @Test
    void protectedEndpointWithoutTokenReturns401() throws Exception {
        mockMvc.perform(get("/api/products"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void apiResponseFormatOnSuccess() throws Exception {
        String json = mockMvc.perform(post("/api/auth/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "email": "format@test.com",
                                  "password": "%s",
                                  "firstName": "Format",
                                  "lastName": "Test"
                                }
                                """.formatted(PASSWORD)))
                .andExpect(status().isOk())
                .andReturn()
                .getResponse()
                .getContentAsString();

        JsonNode root = parseResponse(json);
        assertThat(root.get("success").asBoolean()).isTrue();
        assertThat(root.get("message").asText()).isNotBlank();
        assertThat(root.get("data")).isNotNull();
        assertThat(root.has("errors")).isFalse();
    }
}
