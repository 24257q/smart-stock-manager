package com.example.stockmanager.config;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

/**
 * Loads key=value pairs from backend/.env into system properties when not already set.
 * Spring Boot reads system properties with higher precedence than application.yml defaults.
 */
public final class DotEnvLoader {

    private static final Logger log = LoggerFactory.getLogger(DotEnvLoader.class);

    private DotEnvLoader() {
    }

    public static void loadFromStandardLocations() {
        Set<Path> candidates = new LinkedHashSet<>();
        String userDir = System.getProperty("user.dir", ".");
        candidates.add(Paths.get(userDir, ".env"));
        candidates.add(Paths.get(userDir, "backend", ".env"));
        candidates.add(Paths.get(".env"));
        candidates.add(Paths.get("backend", ".env"));

        for (Path path : candidates) {
            if (Files.isRegularFile(path)) {
                load(path);
                return;
            }
        }
        log.debug("No .env file found in standard locations");
    }

    private static void load(Path path) {
        try {
            List<String> lines = Files.readAllLines(path);
            int loaded = 0;
            for (String rawLine : lines) {
                String line = rawLine.trim();
                if (line.isEmpty() || line.startsWith("#")) {
                    continue;
                }
                int eq = line.indexOf('=');
                if (eq < 1) {
                    continue;
                }
                String key = line.substring(0, eq).trim();
                String value = line.substring(eq + 1).trim();
                if (key.isEmpty()) {
                    continue;
                }
                if (System.getenv(key) != null || System.getProperty(key) != null) {
                    continue;
                }
                System.setProperty(key, value);
                loaded++;
            }
            log.info("Loaded {} variable(s) from {}", loaded, path.toAbsolutePath().normalize());
        } catch (Exception ex) {
            log.warn("Failed to load .env from {}: {}", path, ex.getMessage());
        }
    }
}
