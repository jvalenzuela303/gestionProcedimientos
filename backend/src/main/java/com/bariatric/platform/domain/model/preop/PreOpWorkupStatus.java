package com.bariatric.platform.domain.model.preop;

/**
 * Lifecycle status of a single pre-operative workup item.
 *
 * <p>Valid transitions:
 * <pre>
 *   PENDING → PATIENT_REPORTED (patient self-reports completion)
 *   PATIENT_REPORTED → CONFIRMED (doctor confirms after review)
 *   PENDING | PATIENT_REPORTED → NOT_REQUIRED (doctor waives the requirement)
 * </pre>
 *
 * // COMPLIANCE: HIPAA — status changes are audited at the controller layer
 */
public enum PreOpWorkupStatus {

    /** Item has not been started by the patient. */
    PENDING,

    /** Patient has self-reported completion; pending medical confirmation. */
    PATIENT_REPORTED,

    /** Medical team has verified the item as completed. */
    CONFIRMED,

    /**
     * Doctor has determined this item is not required for this specific patient
     * (e.g., PSG for lower-BMI patients).
     */
    NOT_REQUIRED;

    /** Returns true if the item is considered done (no further action needed). */
    public boolean isDone() {
        return this == CONFIRMED || this == NOT_REQUIRED;
    }
}
