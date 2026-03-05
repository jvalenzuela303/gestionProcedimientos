package com.bariatric.platform.domain.model.patient;

import com.bariatric.platform.domain.model.shared.AnthropometricData;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.util.List;
import java.util.UUID;

/**
 * Core domain aggregate representing a bariatric patient within a clinical center.
 *
 * <p>This is the central entity of the bariatric platform. A Patient aggregate encapsulates:
 * <ul>
 *   <li>Tokenized personal identity (PII never stored in plaintext)</li>
 *   <li>Anthropometric data driving clinical candidacy rules</li>
 *   <li>Comorbidity profile used for IFSO 2022 evaluation</li>
 *   <li>Digital consent record for HIPAA/GDPR compliance</li>
 *   <li>Lifecycle stage tracking through the bariatric care pathway</li>
 *   <li>Current candidacy status (sealed type for exhaustive handling)</li>
 * </ul>
 *
 * <p>IMPORTANT: This record is pure Java 21 — no Spring, no JPA annotations.
 * It lives exclusively in the domain layer. The infrastructure layer maps this
 * to JPA entities separately.
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.502(b) - Minimum necessary: only required clinical data
 * // COMPLIANCE: GDPR Art. 5(1)(c) - Data minimization principle enforced by design
 */
public record Patient(

        /** Synthetic, non-PHI unique identifier for this patient aggregate. */
        PatientId id,

        /**
         * The clinical center (tenant) to which this patient record belongs.
         * All queries and operations must be scoped to this tenant.
         */
        TenantId clinicalCenterId,

        /**
         * Tokenized PII — tokens referencing vault-stored plaintext values.
         * // SECURITY: Never log or expose these tokens in API responses
         */
        PersonalInfoTokens personalInfo,

        /**
         * Anthropometric measurements used for BMI calculation and candidacy evaluation.
         * Immutable; a new Patient instance must be created to update these values.
         */
        AnthropometricData anthropometric,

        /**
         * List of diagnosed comorbidities relevant to bariatric candidacy.
         * Immutable list — use {@link #withComorbidities} to update.
         */
        List<Comorbidity> comorbidities,

        /**
         * List of previous weight-loss treatments attempted (conservative management history).
         * Per IFSO 2022, documented evidence of failed conservative treatment supports
         * surgical candidacy, particularly in the BMI 35-40 range.
         * Examples: "Dieta hipocalórica 6 meses", "Orlistat 1 año", "Balón intragástrico".
         * Immutable list — use {@link #withPreviousTreatments} to update.
         */
        List<String> previousTreatments,

        /**
         * Digitally anchored consent record for treatment and data processing.
         */
        ConsentRecord digitalConsent,

        /**
         * Current position in the bariatric clinical care pathway.
         */
        PatientLifecycleStage lifecycleStage,

        /**
         * Current surgical candidacy status per IFSO 2022 evaluation.
         * Null if candidacy evaluation has not yet been performed.
         */
        CandidacyStatus candidacyStatus,

        /**
         * UUID of the doctor assigned to manage this patient.
         * Nullable — a patient may not have an assigned doctor at registration time.
         */
        UUID assignedDoctorId,

        /**
         * Audit metadata tracking creation and modification actors.
         */
        AuditMetadata audit

) {

    /**
     * Canonical constructor — ensures comorbidities list is always immutable
     * and all required fields are present.
     */
    public Patient {
        if (id == null) throw new IllegalArgumentException("Patient id must not be null");
        if (clinicalCenterId == null) throw new IllegalArgumentException("ClinicalCenterId must not be null");
        if (personalInfo == null) throw new IllegalArgumentException("PersonalInfo must not be null");
        if (anthropometric == null) throw new IllegalArgumentException("AnthropometricData must not be null");
        if (digitalConsent == null) throw new IllegalArgumentException("ConsentRecord must not be null");
        if (lifecycleStage == null) throw new IllegalArgumentException("LifecycleStage must not be null");
        if (audit == null) throw new IllegalArgumentException("AuditMetadata must not be null");
        // Defensive copy to guarantee immutability regardless of what the caller provides
        comorbidities = comorbidities == null ? List.of() : List.copyOf(comorbidities);
        previousTreatments = previousTreatments == null ? List.of() : List.copyOf(previousTreatments);
    }

    /**
     * Determines whether this patient has at least one comorbidity that qualifies
     * for reduced-BMI surgical candidacy per IFSO 2022 borderline criteria.
     *
     * <p>This is used by {@link com.bariatric.platform.domain.service.CandidacyEvaluationService}
     * to evaluate patients with BMI in the 35-40 range.
     *
     * @return true if any comorbidity is qualifying for borderline BMI candidacy
     */
    public boolean hasQualifyingComorbidity() {
        return comorbidities.stream().anyMatch(Comorbidity::isQualifyingForBorderlineBmi);
    }

    /**
     * Determines whether this patient has Type 2 Diabetes Mellitus, which is the
     * sole comorbidity enabling exceptional metabolic surgery candidacy at BMI 30-35.
     *
     * @return true if T2DM is present in the comorbidity list
     */
    public boolean hasDiabetesMellitusType2() {
        return comorbidities.contains(Comorbidity.DIABETES_MELLITUS_TYPE2);
    }

    /**
     * Determines whether this patient has Obstructive Sleep Apnea,
     * which requires a polysomnography study in the pre-operative workup.
     *
     * @return true if OSA is present in the comorbidity list
     */
    public boolean hasObstructiveSleepApnea() {
        return comorbidities.contains(Comorbidity.OBSTRUCTIVE_SLEEP_APNEA);
    }

    /**
     * Determines whether this patient has a cardiovascular comorbidity
     * (coronary heart disease or hypertension) requiring cardiology clearance.
     *
     * @return true if a cardiovascular comorbidity is present
     */
    public boolean hasCardiovascularComorbidity() {
        return comorbidities.contains(Comorbidity.CORONARY_HEART_DISEASE)
                || comorbidities.contains(Comorbidity.HYPERTENSION);
    }

    /**
     * Creates a new Patient with an updated candidacy status, preserving all other fields.
     * Records are immutable, so this uses the "withers" pattern for state transitions.
     *
     * @param newStatus the newly evaluated candidacy status
     * @return a new Patient instance with the updated status
     */
    public Patient withCandidacyStatus(CandidacyStatus newStatus) {
        return new Patient(
                this.id, this.clinicalCenterId, this.personalInfo,
                this.anthropometric, this.comorbidities, this.previousTreatments,
                this.digitalConsent, this.lifecycleStage, newStatus, this.assignedDoctorId, this.audit
        );
    }

    /**
     * Creates a new Patient with an updated lifecycle stage.
     *
     * @param newStage the next lifecycle stage
     * @return a new Patient instance with the updated stage
     */
    public Patient withLifecycleStage(PatientLifecycleStage newStage) {
        return new Patient(
                this.id, this.clinicalCenterId, this.personalInfo,
                this.anthropometric, this.comorbidities, this.previousTreatments,
                this.digitalConsent, newStage, this.candidacyStatus, this.assignedDoctorId, this.audit
        );
    }

    /**
     * Creates a new Patient with an updated comorbidity list.
     * The provided list is defensively copied to maintain immutability.
     *
     * @param updatedComorbidities the new list of comorbidities
     * @return a new Patient instance with the updated comorbidities
     */
    public Patient withComorbidities(List<Comorbidity> updatedComorbidities) {
        return new Patient(
                this.id, this.clinicalCenterId, this.personalInfo,
                this.anthropometric, updatedComorbidities, this.previousTreatments,
                this.digitalConsent, this.lifecycleStage, this.candidacyStatus, this.assignedDoctorId, this.audit
        );
    }

    /**
     * Creates a new Patient with an updated previous treatments list.
     * The provided list is defensively copied to maintain immutability.
     *
     * @param updatedTreatments the new list of previous weight-loss treatments
     * @return a new Patient instance with the updated treatments list
     */
    public Patient withPreviousTreatments(List<String> updatedTreatments) {
        return new Patient(
                this.id, this.clinicalCenterId, this.personalInfo,
                this.anthropometric, this.comorbidities, updatedTreatments,
                this.digitalConsent, this.lifecycleStage, this.candidacyStatus, this.assignedDoctorId, this.audit
        );
    }

    /**
     * Creates a new Patient with updated anthropometric data.
     *
     * @param updatedData the new anthropometric measurements
     * @return a new Patient instance with updated measurements
     */
    public Patient withAnthropometricData(AnthropometricData updatedData) {
        return new Patient(
                this.id, this.clinicalCenterId, this.personalInfo,
                updatedData, this.comorbidities, this.previousTreatments,
                this.digitalConsent, this.lifecycleStage, this.candidacyStatus, this.assignedDoctorId, this.audit
        );
    }

    /**
     * Creates a new Patient with an assigned doctor.
     * Used when a doctor is assigned or reassigned to this patient's care pathway.
     *
     * @param doctorId the UUID of the doctor to assign, or null to remove assignment
     * @return a new Patient instance with the updated doctor assignment
     */
    public Patient withAssignedDoctor(UUID doctorId) {
        return new Patient(
                this.id, this.clinicalCenterId, this.personalInfo,
                this.anthropometric, this.comorbidities, this.previousTreatments,
                this.digitalConsent, this.lifecycleStage, this.candidacyStatus, doctorId, this.audit
        );
    }
}
