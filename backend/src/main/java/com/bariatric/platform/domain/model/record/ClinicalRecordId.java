package com.bariatric.platform.domain.model.record;

import java.util.UUID;

/**
 * Strongly-typed identity for a ClinicalRecord in the bariatric domain.
 *
 * <p>Clinical records are immutable append-only entries. Each version of a record
 * has its own ClinicalRecordId. The chain of versions is linked via previousVersionId.
 */
public record ClinicalRecordId(UUID value) {

    /**
     * Canonical constructor — validates that the UUID is not null.
     */
    public ClinicalRecordId {
        if (value == null) {
            throw new IllegalArgumentException("ClinicalRecordId value must not be null");
        }
    }

    /**
     * Factory method to generate a new random ClinicalRecordId.
     *
     * @return a new ClinicalRecordId backed by a random UUID
     */
    public static ClinicalRecordId generate() {
        return new ClinicalRecordId(UUID.randomUUID());
    }

    /**
     * Reconstruct a ClinicalRecordId from a persisted UUID string.
     *
     * @param value the UUID string representation
     * @return a ClinicalRecordId instance
     */
    public static ClinicalRecordId of(String value) {
        return new ClinicalRecordId(UUID.fromString(value));
    }

    /**
     * Reconstruct a ClinicalRecordId from a persisted UUID.
     *
     * @param value the UUID
     * @return a ClinicalRecordId instance
     */
    public static ClinicalRecordId of(UUID value) {
        return new ClinicalRecordId(value);
    }

    @Override
    public String toString() {
        return value.toString();
    }
}
