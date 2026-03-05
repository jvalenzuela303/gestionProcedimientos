package com.bariatric.platform.domain.model.nutrition;

import java.util.UUID;

/**
 * Strongly-typed identity for a MealEntry in the bariatric domain.
 *
 * // COMPLIANCE: HIPAA — MealEntryId is a synthetic identifier; contains no PHI.
 */
public record MealEntryId(UUID value) {

    public MealEntryId {
        if (value == null) {
            throw new IllegalArgumentException("MealEntryId value must not be null");
        }
    }

    public static MealEntryId generate() {
        return new MealEntryId(UUID.randomUUID());
    }

    public static MealEntryId of(UUID value) {
        return new MealEntryId(value);
    }

    @Override
    public String toString() {
        return value.toString();
    }
}
