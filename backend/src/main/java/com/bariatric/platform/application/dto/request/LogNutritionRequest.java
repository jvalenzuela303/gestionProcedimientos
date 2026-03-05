package com.bariatric.platform.application.dto.request;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;

import java.time.LocalDate;

/**
 * Request DTO for logging a patient's daily nutritional adherence.
 *
 * <p>The patient is identified from the URL path variable, not from this request body.
 * This DTO contains only the clinical adherence data for the given date.
 *
 * // COMPLIANCE: HIPAA — observations may contain clinical context; not logged
 */
public record LogNutritionRequest(

        /**
         * The calendar date this log entry covers.
         * Must not be null. Can be today or a recent past date (backfill).
         */
        @NotNull(message = "logDate is required")
        LocalDate logDate,

        /**
         * Percentage of the daily nutritional plan followed (0-100).
         * 100 = full adherence to prescribed meal plan.
         */
        @Min(value = 0, message = "adherencePercent must be >= 0")
        @Max(value = 100, message = "adherencePercent must be <= 100")
        int adherencePercent,

        /**
         * Number of meals/intakes logged by the patient on this day.
         * Must be a non-negative integer.
         */
        @Min(value = 0, message = "mealsLogged must be >= 0")
        int mealsLogged,

        /**
         * Optional free-text observations from the patient or nutritionist.
         * // SECURITY: Do not log this field — may contain clinical observations
         */
        String observations

) {
}
