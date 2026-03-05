package com.bariatric.platform.domain.model.nutrition;

import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

/**
 * Domain record representing a patient's daily nutritional adherence log.
 *
 * <p>Post-operative bariatric patients follow strict dietary protocols. Each daily
 * log entry captures:
 * <ul>
 *   <li>The percentage of the nutritional plan the patient adhered to</li>
 *   <li>The number of meals/intakes logged versus the daily target</li>
 *   <li>Optional observations from the patient or nutritionist</li>
 * </ul>
 *
 * <p>Nutritional adherence data feeds into the dropout risk scoring model.
 * Persistent low adherence ({@code adherencePercent} < 50% over 7 days) is
 * a contributing factor to the HIGH dropout risk category.
 *
 * <p>One log entry per patient per day — uniqueness enforced at the database level.
 *
 * <p>This is a pure Java 21 record — no Spring or JPA annotations.
 *
 * // COMPLIANCE: HIPAA — dietary data is health information; linked to patient
 *               only via synthetic PatientId. Observations are clinical observations, not PII.
 */
public record NutritionLog(

        /** Unique synthetic identifier for this log entry. */
        NutritionLogId id,

        /** The patient this log entry belongs to. */
        PatientId patientId,

        /** The clinical center (tenant) for this record. */
        TenantId clinicalCenterId,

        /** The calendar date of this nutritional log entry. */
        LocalDate logDate,

        /**
         * Percentage of the daily nutritional plan followed by the patient (0-100).
         * 100 means full adherence; below 50 is considered clinically concerning.
         */
        int adherencePercent,

        /** The number of meals/intakes logged by the patient that day. */
        int mealsLogged,

        /**
         * The daily target number of meals/intakes per the patient's nutritional plan.
         * Typically 6 for post-bariatric patients (frequent small portions).
         */
        int targetMeals,

        /**
         * Optional free-text observations from the patient or nutritionist.
         * // SECURITY: May contain clinical observations — do not log in full
         */
        String observations,

        /** Timestamp when this log entry was created. UTC. */
        Instant createdAt

) {

    /**
     * Canonical constructor — validates business rules.
     */
    public NutritionLog {
        if (id == null) throw new IllegalArgumentException("NutritionLogId must not be null");
        if (patientId == null) throw new IllegalArgumentException("PatientId must not be null");
        if (clinicalCenterId == null) throw new IllegalArgumentException("ClinicalCenterId must not be null");
        if (logDate == null) throw new IllegalArgumentException("LogDate must not be null");
        if (adherencePercent < 0 || adherencePercent > 100) {
            throw new IllegalArgumentException("AdherencePercent must be between 0 and 100; received: " + adherencePercent);
        }
        if (mealsLogged < 0) throw new IllegalArgumentException("MealsLogged must be >= 0");
        if (targetMeals < 1) throw new IllegalArgumentException("TargetMeals must be >= 1");
        if (createdAt == null) throw new IllegalArgumentException("CreatedAt must not be null");
    }

    /**
     * Factory method for creating a new nutrition log entry.
     *
     * @param patientId        the patient
     * @param tenantId         the clinical center
     * @param logDate          the date this log covers
     * @param adherencePercent dietary plan adherence percentage (0-100)
     * @param mealsLogged      actual meals logged
     * @param targetMeals      daily target meals per nutritional plan
     * @param observations     optional clinical observations
     * @return a new NutritionLog with a generated ID and current timestamp
     */
    public static NutritionLog create(PatientId patientId,
                                       TenantId tenantId,
                                       LocalDate logDate,
                                       int adherencePercent,
                                       int mealsLogged,
                                       int targetMeals,
                                       String observations) {
        return new NutritionLog(
                NutritionLogId.generate(),
                patientId,
                tenantId,
                logDate,
                adherencePercent,
                mealsLogged,
                targetMeals,
                observations,
                Instant.now()
        );
    }

    /**
     * Creates an updated NutritionLog with new adherence data (for same-day update).
     *
     * <p>Used when the patient submits an updated log for the same date.
     * The ID and createdAt are preserved.
     *
     * @param updatedAdherence new adherence percentage
     * @param updatedMeals     updated meals logged count
     * @param updatedObs       updated observations
     * @return a new NutritionLog instance with updated adherence data
     */
    public NutritionLog withUpdatedAdherence(int updatedAdherence, int updatedMeals, String updatedObs) {
        return new NutritionLog(
                this.id,
                this.patientId,
                this.clinicalCenterId,
                this.logDate,
                updatedAdherence,
                updatedMeals,
                this.targetMeals,
                updatedObs,
                this.createdAt
        );
    }
}
