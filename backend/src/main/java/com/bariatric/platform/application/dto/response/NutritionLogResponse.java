package com.bariatric.platform.application.dto.response;

import java.time.Instant;
import java.time.LocalDate;

/**
 * Response DTO for nutrition log data.
 *
 * <p>Contains only clinical adherence metrics and synthetic identifiers.
 * No PHI is included.
 *
 * // SECURITY: This DTO is safe to include in API responses — no PHI
 * // COMPLIANCE: HIPAA - Only clinical metrics and synthetic IDs exposed
 */
public record NutritionLogResponse(

        /** The nutrition log entry's synthetic UUID. */
        String id,

        /** The patient's synthetic UUID. */
        String patientId,

        /** The clinical center UUID (tenant). */
        String clinicalCenterId,

        /** The date this log covers. */
        LocalDate logDate,

        /**
         * Percentage of daily nutritional plan followed (0-100).
         * Clinical threshold: < 50% is considered concerning.
         */
        int adherencePercent,

        /** Number of meals/intakes actually logged. */
        int mealsLogged,

        /** Target meals per day per the nutritional plan. */
        int targetMeals,

        /**
         * Calculated adherence ratio: mealsLogged / targetMeals as a percentage.
         * Provides a secondary adherence metric based on meal count.
         */
        int mealAdherencePercent,

        /**
         * Optional clinical observations.
         * // SECURITY: Do not log — may contain clinical observations
         */
        String observations,

        /** Timestamp when this log entry was created. */
        Instant createdAt

) {
}
