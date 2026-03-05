package com.bariatric.platform.domain.model.preop;

import java.time.Instant;
import java.util.UUID;

/**
 * Domain record representing a single pre-operative workup checklist item.
 *
 * <p>Items are generated automatically (IFSO standard set) when a patient
 * first accesses the pre-op checklist. Patients can self-report; doctors confirm.
 *
 * // COMPLIANCE: HIPAA — linked to patient via UUID only; no PII stored here
 */
public record PreOpWorkupItem(

        /** Unique identifier for this checklist item. */
        UUID id,

        /** The patient this item belongs to. */
        UUID patientId,

        /** The clinical center (tenant) owning this item. */
        UUID clinicalCenterId,

        /** Human-readable name, e.g. "Hemograma completo". */
        String itemName,

        /**
         * Grouping category for UI display.
         * Values: laboratory | imaging | evaluation | specialty
         */
        String category,

        /** Current lifecycle status. */
        PreOpWorkupStatus status,

        /** UUID of the doctor/staff who confirmed or waived this item. Nullable. */
        UUID completedById,

        /** Timestamp of confirmation/waiver. Nullable. */
        Instant completedAt,

        /** Optional clinical notes added at confirmation. Nullable. */
        String notes,

        /** Display order within the checklist. */
        int sortOrder,

        /** Timestamp when this item was created. */
        Instant createdAt

) {

    /**
     * Factory method to create a new PENDING workup item.
     *
     * @param patientId        the patient this item belongs to
     * @param clinicalCenterId the tenant owning this item
     * @param itemName         human-readable item name
     * @param category         grouping category
     * @param sortOrder        display order
     * @return a new PreOpWorkupItem with PENDING status
     */
    public static PreOpWorkupItem createPending(UUID patientId, UUID clinicalCenterId,
                                                 String itemName, String category,
                                                 int sortOrder) {
        return new PreOpWorkupItem(
                UUID.randomUUID(), patientId, clinicalCenterId,
                itemName, category, PreOpWorkupStatus.PENDING,
                null, null, null, sortOrder, Instant.now()
        );
    }

    /**
     * Returns a new item with status PATIENT_REPORTED.
     *
     * @return updated item
     */
    public PreOpWorkupItem withPatientReported() {
        return new PreOpWorkupItem(
                id, patientId, clinicalCenterId, itemName, category,
                PreOpWorkupStatus.PATIENT_REPORTED,
                completedById, completedAt, notes, sortOrder, createdAt
        );
    }

    /**
     * Returns a new item with status CONFIRMED.
     *
     * @param doctorId the doctor confirming the item
     * @param notes    optional clinical notes
     * @return updated item
     */
    public PreOpWorkupItem withConfirmed(UUID doctorId, String notes) {
        return new PreOpWorkupItem(
                id, patientId, clinicalCenterId, itemName, category,
                PreOpWorkupStatus.CONFIRMED,
                doctorId, Instant.now(), notes, sortOrder, createdAt
        );
    }

    /**
     * Returns a new item with status NOT_REQUIRED.
     *
     * @param doctorId the doctor waiving the requirement
     * @param notes    optional clinical notes
     * @return updated item
     */
    public PreOpWorkupItem withNotRequired(UUID doctorId, String notes) {
        return new PreOpWorkupItem(
                id, patientId, clinicalCenterId, itemName, category,
                PreOpWorkupStatus.NOT_REQUIRED,
                doctorId, Instant.now(), notes, sortOrder, createdAt
        );
    }

    /** Convenience: true if this item is considered done. */
    public boolean isDone() {
        return status.isDone();
    }
}
