package com.example.stockmanager.config;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import io.zonky.test.db.postgres.embedded.EmbeddedPostgres;
import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.testcontainers.DockerClientFactory;
import org.testcontainers.containers.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;

import java.io.IOException;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Base class for integration tests.
 * Uses Testcontainers PostgreSQL when Docker is available, otherwise embedded PostgreSQL.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.MOCK)
@AutoConfigureMockMvc
@ActiveProfiles("test")
public abstract class AbstractIntegrationTest {

    private static final boolean DOCKER_AVAILABLE = detectDocker();
    private static final PostgreSQLContainer<?> POSTGRES_CONTAINER = startTestcontainersPostgres();
    private static final EmbeddedPostgres EMBEDDED_POSTGRES = startEmbeddedPostgres();

    @Autowired
    protected MockMvc mockMvc;

    @Autowired
    protected ObjectMapper objectMapper;

    @Autowired
    private JdbcTemplate jdbcTemplate;

    @DynamicPropertySource
    static void configureProperties(DynamicPropertyRegistry registry) {
        if (DOCKER_AVAILABLE) {
            registry.add("spring.datasource.url", POSTGRES_CONTAINER::getJdbcUrl);
            registry.add("spring.datasource.username", POSTGRES_CONTAINER::getUsername);
            registry.add("spring.datasource.password", POSTGRES_CONTAINER::getPassword);
        } else {
            registry.add("spring.datasource.url", () -> EMBEDDED_POSTGRES.getJdbcUrl("postgres", "postgres"));
            registry.add("spring.datasource.username", () -> "postgres");
            registry.add("spring.datasource.password", () -> "postgres");
        }
    }

    @BeforeEach
    void cleanDatabase() {
        jdbcTemplate.execute("""
                TRUNCATE TABLE alerts, stock_movements, stocks, products, categories, warehouses, users, companies
                RESTART IDENTITY CASCADE
                """);
    }

    protected String registerBootstrapSuperAdmin(String email, String password) throws Exception {
        return registerUser(email, password, "Super", "Admin", null, null);
    }

    protected String registerCompanyUser(
            String email,
            String password,
            String firstName,
            String lastName,
            String companyName) throws Exception {
        return registerUser(email, password, firstName, lastName, companyName, null);
    }

    protected String registerUser(
            String email,
            String password,
            String firstName,
            String lastName,
            String companyName,
            String role) throws Exception {
        String body = buildRegisterJson(email, password, firstName, lastName, companyName, role);
        ResultActions result = mockMvc.perform(post("/api/auth/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isOk());
        return extractAccessToken(result);
    }

    protected String login(String email, String password) throws Exception {
        String body = objectMapper.writeValueAsString(
                new com.example.stockmanager.auth.LoginRequest(email, password));
        ResultActions result = mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isOk());
        return extractAccessToken(result);
    }

    protected String bearerToken(String token) {
        return "Bearer " + token;
    }

    protected JsonNode parseResponse(String json) throws Exception {
        return objectMapper.readTree(json);
    }

    protected String extractAccessToken(ResultActions result) throws Exception {
        JsonNode root = parseResponse(result.andReturn().getResponse().getContentAsString());
        return root.path("data").path("accessToken").asText();
    }

    protected Long extractUserCompanyId(ResultActions registerResult) throws Exception {
        JsonNode root = parseResponse(registerResult.andReturn().getResponse().getContentAsString());
        JsonNode companyId = root.path("data").path("user").path("companyId");
        return companyId.isNull() ? null : companyId.asLong();
    }

    static boolean usesTestcontainers() {
        return DOCKER_AVAILABLE;
    }

    private static boolean detectDocker() {
        try {
            return DockerClientFactory.instance().isDockerAvailable();
        } catch (Exception ex) {
            return false;
        }
    }

    private static PostgreSQLContainer<?> startTestcontainersPostgres() {
        if (!DOCKER_AVAILABLE) {
            return null;
        }
        PostgreSQLContainer<?> container = new PostgreSQLContainer<>(DockerImageName.parse("postgres:16-alpine"))
                .withDatabaseName("stockmanager_test")
                .withUsername("stockmanager")
                .withPassword("stockmanager");
        container.start();
        return container;
    }

    private static EmbeddedPostgres startEmbeddedPostgres() {
        if (DOCKER_AVAILABLE) {
            return null;
        }
        try {
            return EmbeddedPostgres.builder()
                    .setPort(0)
                    .start();
        } catch (IOException ex) {
            throw new ExceptionInInitializerError(ex);
        }
    }

    private String buildRegisterJson(
            String email,
            String password,
            String firstName,
            String lastName,
            String companyName,
            String role) {
        StringBuilder sb = new StringBuilder("{");
        sb.append("\"email\":\"").append(email).append("\",");
        sb.append("\"password\":\"").append(password).append("\",");
        sb.append("\"firstName\":\"").append(firstName).append("\",");
        sb.append("\"lastName\":\"").append(lastName).append("\"");
        if (companyName != null) {
            sb.append(",\"companyName\":\"").append(companyName).append("\"");
        }
        if (role != null) {
            sb.append(",\"role\":\"").append(role).append("\"");
        }
        sb.append("}");
        return sb.toString();
    }
}
