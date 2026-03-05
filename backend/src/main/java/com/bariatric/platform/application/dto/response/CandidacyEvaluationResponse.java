package com.bariatric.platform.application.dto.response;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * Response DTO for the candidacy evaluation result.
 *
 * <p>Returns the complete IFSO 2022 evaluation outcome including the candidacy
 * status, clinical rationale, required pre-operative workup items, and
 * Phase 3 AI augmentation fields when the Llama 3 engine was consulted.
 *
 * <p>This response is intended for clinical coordinators and doctors to manage
 * their patient workup queues. It contains no PII.
 *
 * // COMPLIANCE: GDPR Art. 22 — The deterministic IFSO rules verdict ({@code status}) is
 *                always present and authoritative. AI fields are supplementary and require
 *                physician review before clinical use.
 */
public record CandidacyEvaluationResponse(

        /** The patient's synthetic UUID identifier. */
        String patientId,

        /**
         * The candidacy status type: "ELIGIBLE", "PENDING", or "NOT_ELIGIBLE".
         * Maps to the sealed interface variants.
         */
        String status,

        /**
         * The clinical rationale for the evaluation outcome.
         * For Pending: null (use pendingItems instead).
         * For Eligible/NotEligible: the reason string from the domain.
         */
        String reason,

        /**
         * For PENDING status: list of pre-operative workup items that must be
         * completed before surgery can be scheduled.
         * Empty for ELIGIBLE and NOT_ELIGIBLE statuses.
         */
        List<String> pendingItems,

        /** The BMI value used for this evaluation. */
        BigDecimal bmi,

        /** The IFSO threshold category this BMI falls into. */
        String bmiCategory,

        /**
         * Whether the patient has at least one qualifying comorbidity
         * for reduced-BMI candidacy.
         */
        boolean hasQualifyingComorbidity,

        /** The timestamp when this evaluation was performed. */
        Instant evaluatedAt,

        // ── Phase 3 AI Augmentation Fields ──────────────────────────────────

        /**
         * Whether the Llama 3 AI engine was consulted during this evaluation.
         * False if Ollama was unavailable, the circuit breaker was open,
         * a contraindication was found before AI consultation, or the caller
         * did not request AI assistance.
         */
        boolean aiUsed,

        /**
         * UUID of the created {@code IaRecommendation} pending physician review.
         * Null if {@code aiUsed = false}.
         *
         * // COMPLIANCE: GDPR Art. 22 — this recommendation MUST be reviewed by a physician
         *                before it can influence any clinical decision.
         */
        UUID aiRecommendationId,

        /**
         * The AI model's self-reported confidence score in [0.0, 1.0].
         * Present only when {@code aiUsed = true}; null otherwise.
         */
        Double aiConfidence,

        /**
         * The Ollama model version tag consulted (e.g., "llama3:8b-instruct-q4_K_M").
         * Null if {@code aiUsed = false}. Recorded for audit trail purposes.
         */
        String aiModelVersion,

        /**
         * True if an absolute clinical contraindication was detected by the
         * hybrid decision engine before AI or full IFSO evaluation could proceed.
         */
        boolean contraindicationFound,

        /** The specific contraindication rule identifier (null if none). */
        String contraindicationRule

) {

    /**
     * Convenience factory method for a Pending evaluation response without AI augmentation.
     *
     * @param patientId             the patient's synthetic ID
     * @param bmi                   the patient's current BMI
     * @param bmiCategory           the BMI category string
     * @param pendingItems          list of required workup items
     * @param hasQualifyingComorbidity whether qualifying comorbidity is present
     * @return a CandidacyEvaluationResponse for Pending status (no AI)
     */
    public static CandidacyEvaluationResponse pending(String patientId, BigDecimal bmi,
                                                       String bmiCategory, List<String> pendingItems,
                                                       boolean hasQualifyingComorbidity) {
        return new CandidacyEvaluationResponse(
                patientId, "PENDING", null, pendingItems,
                bmi, bmiCategory, hasQualifyingComorbidity, Instant.now(),
                false, null, null, null, false, null
        );
    }

    /**
     * Convenience factory method for a Pending response WITH AI augmentation.
     *
     * @param patientId                the patient's synthetic ID
     * @param bmi                      the patient's current BMI
     * @param bmiCategory              the BMI category string
     * @param pendingItems             list of required workup items
     * @param hasQualifyingComorbidity whether qualifying comorbidity is present
     * @param aiRecommendationId       UUID of the created AI recommendation
     * @param aiConfidence             AI model confidence score
     * @param aiModelVersion           the model version tag used
     * @return a CandidacyEvaluationResponse for Pending status with AI
     */
    public static CandidacyEvaluationResponse pendingWithAi(String patientId, BigDecimal bmi,
                                                              String bmiCategory, List<String> pendingItems,
                                                              boolean hasQualifyingComorbidity,
                                                              UUID aiRecommendationId,
                                                              Double aiConfidence,
                                                              String aiModelVersion) {
        return new CandidacyEvaluationResponse(
                patientId, "PENDING", null, pendingItems,
                bmi, bmiCategory, hasQualifyingComorbidity, Instant.now(),
                true, aiRecommendationId, aiConfidence, aiModelVersion,
                false, null
        );
    }

    /**
     * Convenience factory method for a NotEligible evaluation response.
     *
     * @param patientId  the patient's synthetic ID
     * @param bmi        the patient's current BMI
     * @param reason     the clinical rationale for ineligibility
     * @return a CandidacyEvaluationResponse for NotEligible status
     */
    public static CandidacyEvaluationResponse notEligible(String patientId, BigDecimal bmi, String reason) {
        return new CandidacyEvaluationResponse(
                patientId, "NOT_ELIGIBLE", reason, List.of(),
                bmi, "BELOW_THRESHOLD", false, Instant.now(),
                false, null, null, null, false, null
        );
    }

    /**
     * Convenience factory method for a contraindicated evaluation response.
     *
     * @param patientId                the patient's synthetic ID
     * @param contraindicationRule     the rule that triggered the contraindication
     * @param contraindicationDesc     human-readable description
     * @return a CandidacyEvaluationResponse for CONTRAINDICATED status
     */
    public static CandidacyEvaluationResponse contraindicated(String patientId,
                                                               String contraindicationRule,
                                                               String contraindicationDesc) {
        return new CandidacyEvaluationResponse(
                patientId, "CONTRAINDICATED", contraindicationDesc, List.of(),
                null, null, false, Instant.now(),
                false, null, null, null, true, contraindicationRule
        );
    }
}
