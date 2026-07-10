package com.example.stockmanager.config;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.util.Locale;

/**
 * On Windows, use the OS certificate store so outbound HTTPS (Gmail SMTP, Google Routes API,
 * maps.app.goo.gl redirects) can validate TLS certificates. The bundled JRE cacerts alone
 * often fails PKIX validation on Java 21+ Windows installs.
 */
public final class JvmSslInitializer {

    private static final Logger log = LoggerFactory.getLogger(JvmSslInitializer.class);

    private JvmSslInitializer() {
    }

    public static void configure() {
        if (System.getProperty("java.net.preferIPv4Stack") == null) {
            System.setProperty("java.net.preferIPv4Stack", "true");
            log.info("Configured JVM network: preferIPv4Stack=true");
        }

        String os = System.getProperty("os.name", "").toLowerCase(Locale.ROOT);
        if (!os.contains("win")) {
            return;
        }
        if (System.getProperty("javax.net.ssl.trustStoreType") == null) {
            System.setProperty("javax.net.ssl.trustStoreType", "Windows-ROOT");
            log.info("Configured JVM trust store: Windows-ROOT (Windows certificate store)");
        }
    }
}
