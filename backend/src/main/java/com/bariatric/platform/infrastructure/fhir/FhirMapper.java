package com.bariatric.platform.infrastructure.fhir;

import org.hl7.fhir.instance.model.api.IBaseResource;

/**
 * Generic interface for mapping domain objects to FHIR R4 resources and vice versa.
 *
 * <p>Implementations must handle the complete bidirectional mapping between the
 * bariatric platform's domain model and HAPI FHIR R4 resource types.
 *
 * <p>Type parameters:
 * <ul>
 *   <li>{@code D} — the domain model type (e.g., {@code Patient}, {@code ClinicalRecord})</li>
 *   <li>{@code F} — the FHIR resource type (must extend {@link IBaseResource})</li>
 * </ul>
 *
 * <p>All FHIR resources produced by {@code toFhir()} must be validated using
 * {@code FhirValidator} before being exposed through the FHIR API endpoints.
 *
 * @param <D> the domain model type
 * @param <F> the FHIR resource type
 *
 * // COMPLIANCE: HIPAA §164.312(e)(1) - FHIR resources may contain PHI from detokenized
 *                fields. FHIR endpoints must require authentication and audit logging.
 */
public interface FhirMapper<D, F extends IBaseResource> {

    /**
     * Maps a domain object to its FHIR R4 resource representation.
     *
     * <p>Implementations should populate all clinically relevant FHIR elements
     * and use bariatric platform extensions for domain-specific fields that
     * have no standard FHIR equivalent.
     *
     * @param domain the domain object to map
     * @return a populated FHIR resource
     * @throws FhirMappingException if the domain object cannot be mapped to a valid FHIR resource
     */
    F toFhir(D domain);

    /**
     * Maps a FHIR R4 resource back to a domain object.
     *
     * <p>Used for incoming FHIR resources from external systems. May be optional
     * (throw UnsupportedOperationException) if the platform only exports but does
     * not import a particular resource type.
     *
     * @param fhirResource the FHIR resource to map
     * @return the corresponding domain object
     * @throws FhirMappingException if the FHIR resource cannot be mapped to a valid domain object
     */
    D toDomain(F fhirResource);

    /**
     * Exception thrown when a FHIR mapping operation fails.
     */
    class FhirMappingException extends RuntimeException {
        public FhirMappingException(String message) {
            super(message);
        }

        public FhirMappingException(String message, Throwable cause) {
            super(message, cause);
        }
    }
}
