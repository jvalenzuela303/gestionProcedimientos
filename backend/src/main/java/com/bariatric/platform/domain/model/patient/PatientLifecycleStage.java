package com.bariatric.platform.domain.model.patient;

/**
 * Represents the clinical lifecycle stage of a bariatric patient from initial
 * registration through long-term post-operative retention.
 *
 * <p>Bariatric treatment is a multi-year journey. This enum tracks the patient's
 * position in the clinical pathway, gating actions that are only valid at specific
 * stages (e.g., surgery scheduling requires CANDIDACY_EVALUATION to be completed).
 *
 * <p>Valid lifecycle transitions:
 * <pre>
 * REGISTRATION → CANDIDACY_EVALUATION → PRE_OP_WORKUP → SURGERY_SCHEDULED
 *   → POST_OPERATIVE_FOLLOW_UP → LONG_TERM_RETENTION
 *
 * Any stage → ABANDONED (patient drops out or is lost to follow-up)
 * </pre>
 */
public enum PatientLifecycleStage {

    /**
     * Initial stage: patient has been registered in the system with basic demographic
     * and anthropometric data. Candidacy evaluation has not yet been performed.
     */
    REGISTRATION,

    /**
     * The patient's BMI and comorbidities are being evaluated against IFSO 2022
     * criteria to determine surgical candidacy. Pre-operative studies may be ordered.
     */
    CANDIDACY_EVALUATION,

    /**
     * Patient has been deemed a surgical candidate. Completing the pre-operative
     * workup (blood tests, cardiology clearance, psychological evaluation, etc.).
     */
    PRE_OP_WORKUP,

    /**
     * All pre-operative requirements have been satisfied and a surgery date has
     * been booked in the clinical center's operating room schedule.
     */
    SURGERY_SCHEDULED,

    /**
     * Surgery has been performed. Patient is in the active post-operative follow-up
     * phase (typically 0-12 months), with regular clinical visits.
     */
    POST_OPERATIVE_FOLLOW_UP,

    /**
     * Patient has successfully completed the structured post-operative phase and
     * is maintained in long-term surveillance (annual or biannual check-ups).
     */
    LONG_TERM_RETENTION,

    /**
     * Patient has withdrawn from the program, was lost to follow-up, or the
     * clinical relationship was otherwise terminated. Clinical data is retained
     * per HIPAA/GDPR retention schedules but no active management occurs.
     */
    ABANDONED;

    /**
     * Validates that a lifecycle transition is clinically valid.
     * Enforces the directed acyclic graph of allowed stage progressions.
     *
     * @param from the current lifecycle stage
     * @param to the target lifecycle stage
     * @return true if the transition is allowed
     */
    public static boolean isValidTransition(PatientLifecycleStage from, PatientLifecycleStage to) {
        if (to == ABANDONED) {
            return true; // Any stage can transition to ABANDONED
        }
        return switch (from) {
            case REGISTRATION -> to == CANDIDACY_EVALUATION;
            case CANDIDACY_EVALUATION -> to == PRE_OP_WORKUP;
            case PRE_OP_WORKUP -> to == SURGERY_SCHEDULED;
            case SURGERY_SCHEDULED -> to == POST_OPERATIVE_FOLLOW_UP;
            case POST_OPERATIVE_FOLLOW_UP -> to == LONG_TERM_RETENTION;
            case LONG_TERM_RETENTION, ABANDONED -> false;
        };
    }
}
