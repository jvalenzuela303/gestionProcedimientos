package com.bariatric.platform.domain.model.photo;

import java.util.UUID;

/**
 * Strongly-typed identity for a PatientPhoto in the bariatric domain.
 *
 * <p>Progress photos document the patient's physical transformation across
 * the bariatric lifecycle (pre-operative, 1 month, 3 months, 6 months, 1 year, etc.).
 * A typed wrapper prevents accidental cross-entity identity confusion.
 *
 * // COMPLIANCE: HIPAA — photos are PHI; this ID is synthetic and contains no PII
 */
public record PatientPhotoId(UUID value) {

    /**
     * Canonical constructor — validates that the UUID is not null.
     */
    public PatientPhotoId {
        if (value == null) {
            throw new IllegalArgumentException("PatientPhotoId value must not be null");
        }
    }

    /**
     * Factory method to generate a new random PatientPhotoId.
     *
     * @return a new PatientPhotoId backed by a random UUID
     */
    public static PatientPhotoId generate() {
        return new PatientPhotoId(UUID.randomUUID());
    }

    /**
     * Reconstruct a PatientPhotoId from a persisted UUID.
     *
     * @param value the UUID
     * @return a PatientPhotoId instance
     */
    public static PatientPhotoId of(UUID value) {
        return new PatientPhotoId(value);
    }

    /**
     * Reconstruct a PatientPhotoId from a persisted UUID string.
     *
     * @param value the UUID string representation
     * @return a PatientPhotoId instance
     */
    public static PatientPhotoId of(String value) {
        return new PatientPhotoId(UUID.fromString(value));
    }

    @Override
    public String toString() {
        return value.toString();
    }
}
