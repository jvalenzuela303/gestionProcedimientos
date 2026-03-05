package com.bariatric.platform.application.dto.request;

/**
 * Request DTO for updating a clinical center's operational configuration.
 *
 * <p>All fields are optional (nullable) — only provided fields are updated.
 * This follows a partial-update (PATCH) semantic while using a PUT endpoint
 * for simplicity. The interactor skips null fields.
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.308(a)(4) - Access control:
 *               Center configuration changes are ADMIN-only and audit-logged
 */
public record UpdateCenterConfigRequest(

        /**
         * New maximum daily surgery capacity slots.
         * Null = no change. Must be >= 1 if provided.
         * Revision surgeries consume 2 slots; standard procedures consume 1.
         */
        Integer maxDailySurgeries,

        /**
         * New IANA time zone identifier for the center (e.g., "America/Santiago").
         * Used for interpreting scheduled surgery times in the local context.
         * Null = no change.
         */
        String timeZone

) {
}
