package com.bariatric.platform.infrastructure.config;

import ca.uhn.fhir.context.FhirContext;
import ca.uhn.fhir.parser.IParser;
import ca.uhn.fhir.validation.FhirValidator;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Spring configuration for HAPI FHIR R4 context and related beans.
 *
 * <p>Configures the singleton {@link FhirContext} for FHIR R4, which is thread-safe
 * and expensive to instantiate — it should be created once per application lifecycle.
 *
 * <p>The FhirContext is used for:
 * <ul>
 *   <li>Serializing FHIR resources to JSON/XML for API responses</li>
 *   <li>Deserializing incoming FHIR resources from external systems</li>
 *   <li>Creating FhirValidator instances for resource validation before export</li>
 * </ul>
 *
 * // COMPLIANCE: HIPAA §164.312(e)(1) — FHIR is used for data exchange; all FHIR
 *                endpoints must be authenticated and transport-encrypted (TLS 1.2+).
 */
@Configuration
public class FhirConfig {

    /**
     * Creates the singleton FHIR R4 context.
     *
     * <p>FhirContext creation is expensive (parses FHIR structure definitions) and
     * must be a singleton. This bean is thread-safe and shared across all FHIR mappers.
     *
     * @return FHIR R4 context
     */
    @Bean
    public FhirContext fhirContext() {
        FhirContext context = FhirContext.forR4();
        // NOTE: getRestfulClientFactory() requires hapi-fhir-client (not in classpath in dev).
        // Socket timeout config omitted; add hapi-fhir-client dependency if REST client is needed.
        return context;
    }

    /**
     * Creates a FHIR JSON parser for serializing resources in API responses.
     *
     * <p>JSON is the preferred FHIR encoding for REST API responses per HL7 FHIR R4 spec.
     *
     * @param fhirContext the FHIR R4 context
     * @return a FHIR JSON parser
     */
    @Bean(name = "fhirJsonParser")
    public IParser fhirJsonParser(FhirContext fhirContext) {
        IParser parser = fhirContext.newJsonParser();
        parser.setPrettyPrint(false); // Compact JSON for API responses
        parser.setStripVersionsFromReferences(false);
        parser.setOverrideResourceIdWithBundleEntryFullUrl(false);
        return parser;
    }

    /**
     * Creates a FHIR validator for validating resources before export.
     *
     * <p>Validation ensures that produced FHIR resources conform to the R4 specification
     * and the bariatric platform's custom profiles. Resources failing validation
     * should not be exposed through FHIR API endpoints.
     *
     * @param fhirContext the FHIR R4 context
     * @return a FhirValidator instance
     */
    @Bean
    public FhirValidator fhirValidator(FhirContext fhirContext) {
        return fhirContext.newValidator();
    }
}
