package com.bariatric.platform;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;
import org.springframework.scheduling.annotation.EnableAsync;
import org.springframework.scheduling.annotation.EnableScheduling;

/**
 * Entry point for the Bariatric Platform backend.
 *
 * <p>This application implements a HIPAA/GDPR-compliant clinical management system
 * for bariatric surgical procedures, supporting multi-tenant operation across
 * clinical centers, AI-assisted candidacy evaluation, and HL7 FHIR interoperability.
 *
 * <p>Architecture: Hexagonal (Ports and Adapters) — the domain layer is completely
 * isolated from Spring and JPA concerns.
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.312 - Technical safeguards active via Spring Security
 * // COMPLIANCE: GDPR Art. 25 - Privacy by design enforced at architecture level
 */
@SpringBootApplication
@ConfigurationPropertiesScan
@EnableAsync
@EnableScheduling
public class BariatricPlatformApplication {

    public static void main(String[] args) {
        SpringApplication.run(BariatricPlatformApplication.class, args);
    }
}
