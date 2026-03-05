package com.bariatric.platform.application.dto.response;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * Response DTO for the dropout risk prediction use case.
 *
 * <p>Returns the result of a hybrid deterministic + AI dropout risk assessment
 * for a bariatric patient. The response includes:
 * <ul>
 *   <li>The numeric risk score (0-100) from the deterministic scoring model</li>
 *   <li>The categorical risk level for clinical triage</li>
 *   <li>The specific factors contributing to the risk score (for clinical transparency)</li>
 *   <li>AI-generated retention strategies (when available and reviewed)</li>
 * </ul>
 *
 * <p>Clinical Action Thresholds:
 * <ul>
 *   <li>LOW (0-29): standard protocol — no additional action</li>
 *   <li>MODERATE (30-54): proactive outreach within 14 days</li>
 *   <li>HIGH (55-79): urgent contact within 72 hours</li>
 *   <li>CRITICAL (80-100): immediate intervention — escalate to surgeon</li>
 * </ul>
 *
 * // COMPLIANCE: HIPAA — this response contains only clinical metrics and synthetic
 *                IDs. No PHI is included. Safe to log and include in clinical dashboards.
 */
public record DropoutRiskResponse(

        /** The patient's synthetic UUID identifier. */
        UUID patientId,

        /** The clinical center context for this assessment. */
        UUID clinicalCenterId,

        /**
         * Numeric dropout risk score in [0, 100].
         * Higher scores indicate greater risk of program abandonment.
         */
        int riskScore,

        /**
         * Categorical risk level: LOW, MODERATE, HIGH, or CRITICAL.
         * Drives the clinical intervention protocol to apply.
         */
        String riskLevel,

        /**
         * Human-readable descriptions of the active risk factors that contributed
         * to the score. Includes the protective factors with negative contributions.
         * Used by clinical staff to understand the patient's specific risk profile.
         */
        List<String> activeRiskFactors,

        /**
         * AI-generated retention strategy suggestions.
         * Null if Ollama was unavailable, the risk was LOW (AI not invoked),
         * or the AI recommendation has not yet been reviewed by a physician.
         *
         * // COMPLIANCE: GDPR Art. 22 — strategies here reflect reviewed AI content
         *                or null; unreviewed AI content is not surfaced in this field.
         */
        String retentionStrategies,

        /**
         * UUID of the IaRecommendation containing the full AI output (pending review).
         * Null if AI was not used for this assessment.
         */
        UUID aiRecommendationId,

        /**
         * Whether an AI recommendation was generated for this assessment.
         * The recommendation may still be pending physician review.
         */
        boolean aiRecommendationGenerated,

        /** Timestamp when this risk assessment was performed. */
        Instant assessedAt

) {

    /**
     * Factory method for a low-risk assessment result (no AI invoked).
     *
     * @param patientId        the patient's synthetic UUID
     * @param clinicalCenterId the clinical center UUID
     * @param riskScore        the computed risk score
     * @param activeFactors    contributing risk factors
     * @return a DropoutRiskResponse for LOW risk
     */
    public static DropoutRiskResponse lowRisk(UUID patientId, UUID clinicalCenterId,
                                               int riskScore, List<String> activeFactors) {
        return new DropoutRiskResponse(
                patientId, clinicalCenterId, riskScore, "LOW",
                activeFactors, null, null, false, Instant.now()
        );
    }

    /**
     * Factory method for a risk assessment with AI augmentation.
     *
     * @param patientId              the patient's synthetic UUID
     * @param clinicalCenterId       the clinical center UUID
     * @param riskScore              the computed risk score
     * @param riskLevel              categorical risk level
     * @param activeFactors          contributing risk factors
     * @param aiRecommendationId     UUID of the generated AI recommendation
     * @return a DropoutRiskResponse with AI augmentation pending review
     */
    public static DropoutRiskResponse withAiRecommendation(UUID patientId, UUID clinicalCenterId,
                                                            int riskScore, String riskLevel,
                                                            List<String> activeFactors,
                                                            UUID aiRecommendationId) {
        return new DropoutRiskResponse(
                patientId, clinicalCenterId, riskScore, riskLevel,
                activeFactors, null, aiRecommendationId, true, Instant.now()
        );
    }
}
