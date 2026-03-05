package com.bariatric.platform.application.dto.response;

import com.bariatric.platform.domain.model.nutrition.MealEntry;

/**
 * Response DTO for a single meal entry.
 *
 * @param id        UUID of the entry
 * @param patientId patient UUID
 * @param logDate   ISO date string (e.g. "2026-02-27")
 * @param mealType  BREAKFAST | MID_MORNING | LUNCH | AFTERNOON | DINNER | SNACK
 * @param foodName  name of the food/dish
 * @param quantity  optional portion description
 * @param notes     optional note
 * @param loggedAt  ISO 8601 timestamp (UTC) when the entry was created
 */
public record MealEntryResponse(
        String id,
        String patientId,
        String logDate,
        String mealType,
        String foodName,
        String quantity,
        String notes,
        String loggedAt
) {

    public static MealEntryResponse from(MealEntry entry) {
        return new MealEntryResponse(
                entry.id().toString(),
                entry.patientId().value().toString(),
                entry.logDate().toString(),
                entry.mealType(),
                entry.foodName(),
                entry.quantity(),
                entry.notes(),
                entry.loggedAt().toString()
        );
    }
}
