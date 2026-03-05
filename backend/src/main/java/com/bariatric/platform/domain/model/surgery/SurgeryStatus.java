package com.bariatric.platform.domain.model.surgery;

/**
 * Lifecycle status of a bariatric surgical procedure.
 *
 * <p>The status tracks the surgery from scheduling through completion or cancellation.
 * Status transitions are strictly validated to prevent invalid state changes
 * (e.g., completing a cancelled surgery).
 *
 * <p>Valid transitions:
 * <pre>
 * SCHEDULED → IN_PROGRESS → COMPLETED
 * SCHEDULED → CANCELLED
 * IN_PROGRESS → CANCELLED (emergency cancellation only)
 * </pre>
 */
public enum SurgeryStatus {

    /**
     * Surgery has been booked in the OR schedule. The operating room slot
     * is reserved and the patient is in pre-operative preparation.
     */
    SCHEDULED,

    /**
     * Surgery is currently being performed. The patient is on the operating table.
     * This status is set when the procedure begins.
     */
    IN_PROGRESS,

    /**
     * Surgery was successfully completed. The OR slot is released and
     * post-operative follow-up protocol begins.
     */
    COMPLETED,

    /**
     * Surgery was cancelled before or during the procedure. The OR slot is released.
     * A cancellation reason must be recorded in the clinical notes.
     */
    CANCELLED;

    /**
     * Validates that a surgery status transition is clinically permissible.
     *
     * @param from the current surgery status
     * @param to   the target surgery status
     * @return true if the transition is valid
     */
    public static boolean isValidTransition(SurgeryStatus from, SurgeryStatus to) {
        return switch (from) {
            case SCHEDULED -> to == IN_PROGRESS || to == CANCELLED;
            case IN_PROGRESS -> to == COMPLETED || to == CANCELLED;
            case COMPLETED, CANCELLED -> false; // Terminal states
        };
    }
}
