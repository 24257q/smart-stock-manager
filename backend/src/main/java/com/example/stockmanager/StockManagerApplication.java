package com.example.stockmanager;

import com.example.stockmanager.config.DotEnvLoader;
import com.example.stockmanager.config.JvmSslInitializer;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
public class StockManagerApplication {

    public static void main(String[] args) {
        JvmSslInitializer.configure();
        DotEnvLoader.loadFromStandardLocations();
        SpringApplication.run(StockManagerApplication.class, args);
    }
}
