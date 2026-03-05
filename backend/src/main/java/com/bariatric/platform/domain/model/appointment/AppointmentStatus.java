package com.bariatric.platform.domain.model.appointment;

/**
 * Lifecycle states of a clinical appointment in the bariatric care pathway.
 *
 * <p>Valid state transitions:
 * <pre>
 * SCHEDULED → COMPLETED  (attended)
 * SCHEDULED → CANCELLED  (cancelled by staff or patient)
 * SCHEDULED → NO_SHOW    (patient did not appear without cancelling)
 * </pre>
 *
 * <p>COMPLETED, CANCELLED, and NO_SHOW are terminal states.
 * NO_SHOW events are clinically significant: two or more consecutive NO_SHOW
 * events trigger the dropout risk assessment pipeline.
 */
public enum AppointmentStatus {

    /** Appointment has been booked and is awaiting the scheduled date. */
    SCHEDULED,

    /** Patient attended the appointment and the visit was completed. */
    COMPLETED,

    /** Appointment was cancelled by either the patient or clinical staff. */
    CANCELLED,

    /**
     * Patient did not attend and did not cancel in advance.
     * Two consecutive NO_SHOW events trigger dropout risk re-evaluation.
     */
    NO_SHOW;

    /**
     * Validates whether a status transition from the current state to {@code next}
     * is clinically and operationally permitted.
     *
     * <p>Rules:
     * <ul>
     *   <li>Only SCHEDULED appointments can transition to another state.</li>
     *   <li>COMPLETED, CANCELLED, and NO_SHOW are terminal states.</li>
     * </ul>
     *
     * @param current the current appointment status
     * @param next    the requested target status
     * @return true if the transition is valid
     */
    public static boolean isValidTransition(AppointmentStatus current, AppointmentStatus next) {
        if (current == SCHEDULED) {
            return next == COMPLETED || next == CANCELLED || next == NO_SHOW;
        }
        // Terminal states cannot transition further
        return false;
    }
}
