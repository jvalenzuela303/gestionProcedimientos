package com.bariatric.platform.application.dto.response;

import java.util.List;

/**
 * Response DTO for the pre-operative workup checklist.
 *
 * <p>Returned by {@code GET /api/v1/patients/{patientId}/pre-op-workup}.
 */
public record PreOpWorkupResponse(

        /** The patient's UUID as string. */
        String patientId,

        /** Total number of checklist items. */
        int totalItems,

        /** Items with status CONFIRMED or NOT_REQUIRED. */
        int confirmedItems,

        /** Items reported by patient but not yet confirmed by doctor. */
        int patientReportedItems,

        /** Items not yet started. */
        int pendingItems,

        /**
         * Aggregate status:
         * "COMPLETE" when all items are done (confirmed or not-required),
         * "IN_PROGRESS" when at least one item is confirmed/reported,
         * "PENDING" when no items have been touched.
         */
        String overallStatus,

        /** Ordered list of checklist items with individual statuses. */
        List<PreOpWorkupItemResponse> items

) {

    /**
     * Nested DTO for a single workup item.
     */
    public record PreOpWorkupItemResponse(

            /** Item UUID as string. */
            String id,

            /** Human-readable item name, e.g. "Hemograma completo". */
            String name,

            /** Category: laboratory | imaging | evaluation | specialty. */
            String category,

            /** Status: PENDING | PATIENT_REPORTED | CONFIRMED | NOT_REQUIRED. */
            String status,

            /** ISO-8601 timestamp of confirmation, or null. */
            String completedAt,

            /** Optional notes from the confirming doctor. */
            String notes

    ) {}
}
