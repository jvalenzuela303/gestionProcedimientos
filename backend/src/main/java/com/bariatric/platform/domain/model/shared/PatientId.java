package com.bariatric.platform.domain.model.shared;

import java.util.UUID;

/**
 * Strongly-typed identity for a Patient in the bariatric domain.
 *
 * <p>Using a record wrapper (not a raw UUID) ensures that patient identifiers cannot
 * be accidentally passed where a SurgeryId or DoctorId is expected, preventing
 * a class of programming errors in clinical workflows where identity confusion
 * could have patient-safety implications.
 *
 * // COMPLIANCE: HIPAA - PatientId is a synthetic identifier; never contains PHI
 */
public record PatientId(UUID value) {

    /**
     * Canonical constructor — validates that the UUID is not null.
     */
    public PatientId {
        if (value == null) {
            throw new IllegalArgumentException("PatientId value must not be null");
        }
    }

    /**
     * Factory method to generate a new random PatientId.
     *
     * @return a new PatientId backed by a random UUID
     */
    public static PatientId generate() {
        return new PatientId(UUID.randomUUID());
    }

    /**
     * Factory method to reconstruct a PatientId from a persisted UUID string.
     *
     * @param value the UUID string representation
     * @return a PatientId instance
     */
    public static PatientId of(String value) {
        return new PatientId(UUID.fromString(value));
    }

    /**
     * Factory method to reconstruct a PatientId from a persisted UUID.
     *
     * @param value the UUID
     * @return a PatientId instance
     */
    public static PatientId of(UUID value) {
        return new PatientId(value);
    }

    @Override
    public String toString() {
        return value.toString();
    }
}
