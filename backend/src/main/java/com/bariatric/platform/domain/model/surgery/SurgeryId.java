package com.bariatric.platform.domain.model.surgery;

import java.util.UUID;

/**
 * Strongly-typed identity for a bariatric Surgery aggregate.
 *
 * <p>A separate identity type for surgery prevents confusion with patient or doctor IDs
 * in complex clinical workflows where multiple identifiers are in scope simultaneously.
 */
public record SurgeryId(UUID value) {

    /**
     * Canonical constructor — validates that the UUID is not null.
     */
    public SurgeryId {
        if (value == null) {
            throw new IllegalArgumentException("SurgeryId value must not be null");
        }
    }

    /**
     * Factory method to generate a new random SurgeryId for a new surgery booking.
     *
     * @return a new SurgeryId backed by a random UUID
     */
    public static SurgeryId generate() {
        return new SurgeryId(UUID.randomUUID());
    }

    /**
     * Reconstruct a SurgeryId from a persisted UUID string.
     *
     * @param value the UUID string representation
     * @return a SurgeryId instance
     */
    public static SurgeryId of(String value) {
        return new SurgeryId(UUID.fromString(value));
    }

    /**
     * Reconstruct a SurgeryId from a persisted UUID.
     *
     * @param value the UUID
     * @return a SurgeryId instance
     */
    public static SurgeryId of(UUID value) {
        return new SurgeryId(value);
    }

    @Override
    public String toString() {
        return value.toString();
    }
}
