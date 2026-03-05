package com.bariatric.platform.application.dto.response;

import java.util.List;

/**
 * Response DTO for the daily surgery calendar view.
 *
 * <p>Aggregates capacity utilization data alongside the list of individual surgeries
 * scheduled on a specific date. Clinical coordinators use this view to manage
 * OR slot allocation and confirm the center has not exceeded its daily capacity limit.
 *
 * // COMPLIANCE: HIPAA — Contains no PHI; references only synthetic surgery and patient IDs
 */
public record SurgeryCalendarResponse(

        /** The calendar date this response represents (YYYY-MM-DD format). */
        String date,

        /**
         * The maximum surgery capacity slots configured for this clinical center.
         * Revision surgeries consume 2 slots; standard procedures consume 1.
         */
        int maxDailySlots,

        /** Total capacity slots consumed by confirmed (non-cancelled) surgeries on this date. */
        int usedSlots,

        /**
         * Remaining available capacity slots on this date.
         * {@code availableSlots = maxDailySlots - usedSlots}.
         */
        int availableSlots,

        /**
         * List of individual surgeries scheduled on this date.
         * Ordered by scheduled start time ascending.
         */
        List<SurgeryResponse> surgeries

) {
}
