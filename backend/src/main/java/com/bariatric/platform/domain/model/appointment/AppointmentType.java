package com.bariatric.platform.domain.model.appointment;

/**
 * Enumerates the clinical appointment types supported by the bariatric care pathway.
 *
 * <p>Each type corresponds to a distinct specialist consultation that a bariatric
 * patient undergoes during their pre-operative and post-operative journey:
 * <ul>
 *   <li>CLINICAL — General bariatric surgeon consultation</li>
 *   <li>NUTRITIONAL — Dietitian/nutritionist follow-up (mandatory pre-op and post-op)</li>
 *   <li>PSYCHOLOGICAL — Psychological clearance evaluation (IFSO requirement)</li>
 *   <li>ANESTHESIA — Pre-anesthesia assessment (required before surgery)</li>
 *   <li>FOLLOW_UP — General post-operative check-up</li>
 * </ul>
 *
 * <p>The appointment type drives which specialist must be booked and which
 * clinical protocol checklist items are fulfilled.
 */
public enum AppointmentType {

    /** General bariatric surgeon consultation (initial or follow-up). */
    CLINICAL("Consulta Clínica"),

    /** Dietitian or nutritionist consultation for meal planning and post-op adherence. */
    NUTRITIONAL("Consulta Nutricional"),

    /** Psychological evaluation required by IFSO 2022 pre-operative criteria. */
    PSYCHOLOGICAL("Evaluación Psicológica"),

    /** Pre-anesthesia risk assessment by the anesthesiologist. */
    ANESTHESIA("Evaluación Anestésica"),

    /** General post-operative follow-up visit (may be any specialist). */
    FOLLOW_UP("Seguimiento Post-Operatorio");

    private final String clinicalDisplayName;

    AppointmentType(String clinicalDisplayName) {
        this.clinicalDisplayName = clinicalDisplayName;
    }

    /**
     * Returns the Spanish clinical display name for this appointment type,
     * used in patient-facing interfaces and clinical reports.
     *
     * @return the human-readable clinical name
     */
    public String getClinicalDisplayName() {
        return clinicalDisplayName;
    }
}
