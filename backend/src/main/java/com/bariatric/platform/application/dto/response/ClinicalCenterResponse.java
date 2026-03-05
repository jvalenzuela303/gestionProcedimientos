package com.bariatric.platform.application.dto.response;

/**
 * Response DTO for clinical center (tenant) data.
 *
 * <p>Used by the admin interface to list and manage clinical centers.
 * Contains operational configuration parameters — no patient data.
 *
 * // COMPLIANCE: HIPAA — Clinical center config is administrative data, not PHI
 */
public record ClinicalCenterResponse(

        /** The clinical center's UUID (also the tenant identifier). */
        String id,

        /** The center's display name. */
        String name,

        /** Tax/fiscal identification number of the center. */
        String taxId,

        /** Physical address of the center. */
        String address,

        /** IANA time zone identifier (e.g., "America/Santiago"). */
        String timeZone,

        /**
         * Maximum daily surgery capacity slots.
         * Revision surgeries consume 2 slots; standard procedures consume 1.
         */
        int maxDailySurgeries,

        /** Whether the center is active and accepting new registrations. */
        boolean isActive

) {
}
