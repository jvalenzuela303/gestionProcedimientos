package com.bariatric.platform.domain.model.nutrition;

import java.util.UUID;

/**
 * Strongly-typed identity for a NutritionLog entry in the bariatric domain.
 *
 * // COMPLIANCE: HIPAA — NutritionLogId is a synthetic identifier, contains no PHI
 */
public record NutritionLogId(UUID value) {

    /**
     * Canonical constructor — validates the UUID is not null.
     */
    public NutritionLogId {
        if (value == null) {
            throw new IllegalArgumentException("NutritionLogId value must not be null");
        }
    }

    /**
     * Generates a new random NutritionLogId.
     *
     * @return a new NutritionLogId backed by a random UUID
     */
    public static NutritionLogId generate() {
        return new NutritionLogId(UUID.randomUUID());
    }

    /**
     * Reconstructs a NutritionLogId from a persisted UUID.
     *
     * @param value the UUID
     * @return a NutritionLogId instance
     */
    public static NutritionLogId of(UUID value) {
        return new NutritionLogId(value);
    }

    @Override
    public String toString() {
        return value.toString();
    }
}
