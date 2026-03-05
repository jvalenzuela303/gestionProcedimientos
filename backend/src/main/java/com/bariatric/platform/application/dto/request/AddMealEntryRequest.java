package com.bariatric.platform.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

/**
 * Request body for adding an individual meal entry.
 *
 * @param mealType  one of BREAKFAST, MID_MORNING, LUNCH, AFTERNOON, DINNER, SNACK
 * @param foodName  name of the food or dish consumed
 * @param quantity  optional portion description (e.g. "200g", "1 cup")
 * @param notes     optional clinical or patient note
 * @param logDate   optional ISO date string (defaults to today if absent)
 */
public record AddMealEntryRequest(

        @NotBlank
        @Pattern(
            regexp = "BREAKFAST|MID_MORNING|LUNCH|AFTERNOON|DINNER|SNACK",
            message = "mealType must be one of: BREAKFAST, MID_MORNING, LUNCH, AFTERNOON, DINNER, SNACK"
        )
        String mealType,

        @NotBlank
        String foodName,

        String quantity,

        String notes,

        /** Optional — ISO 8601 date string (e.g. "2026-02-27"). Defaults to today. */
        String logDate

) {}
