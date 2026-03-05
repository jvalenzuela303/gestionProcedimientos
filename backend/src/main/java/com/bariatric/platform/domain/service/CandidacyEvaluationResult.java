package com.bariatric.platform.domain.service;

import com.bariatric.platform.domain.model.shared.ClinicalStatus;

import java.util.List;

/**
 * Immutable result record from the {@link CandidacyEvaluationService} deterministic engine.
 *
 * <p>Carries the full evaluation output so that the {@code HybridDecisionEngine} can:
 * <ul>
 *   <li>Detect AI/deterministic discrepancies (e.g., AI says NO_APTO on an APTO base)</li>
 *   <li>Aggregate the reasoning narrative for clinical documentation</li>
 *   <li>Pass mandatory missing studies to the response DTO</li>
 *   <li>Preserve all applied IFSO rules for audit purposes</li>
 * </ul>
 *
 * <p>This is a domain-layer type — no Spring or JPA imports.
 *
 * @param status                  the deterministic candidacy outcome
 * @param reasoning               human-readable explanation of the evaluation result
 * @param appliedRules            list of rule IDs that influenced the decision
 * @param missingMandatoryStudies list of mandatory pre-operative studies not yet completed
 * @param requiresHumanReview     whether the deterministic result requires physician sign-off
 * @param reviewReason            clinical reason for requiring human review (may be null)
 */
public record CandidacyEvaluationResult(
        ClinicalStatus status,
        String reasoning,
        List<String> appliedRules,
        List<String> missingMandatoryStudies,
        boolean requiresHumanReview,
        String reviewReason
) {

    /**
     * Compact constructor validating required fields.
     */
    public CandidacyEvaluationResult {
        if (status == null) {
            throw new IllegalArgumentException("CandidacyEvaluationResult: status must not be null");
        }
        appliedRules = appliedRules != null ? List.copyOf(appliedRules) : List.of();
        missingMandatoryStudies = missingMandatoryStudies != null
                ? List.copyOf(missingMandatoryStudies) : List.of();
    }

    /**
     * Factory for an APTO result (patient meets IFSO criteria, workup items listed).
     *
     * @param reasoning              clinical explanation
     * @param appliedRules           IFSO rules evaluated
     * @param missingMandatoryStudies mandatory pre-op studies pending
     * @return an APTO CandidacyEvaluationResult
     */
    public static CandidacyEvaluationResult apto(String reasoning,
                                                   List<String> appliedRules,
                                                   List<String> missingMandatoryStudies) {
        return new CandidacyEvaluationResult(
                ClinicalStatus.APTO, reasoning, appliedRules, missingMandatoryStudies, false, null);
    }

    /**
     * Factory for a NO_APTO result (does not meet IFSO criteria).
     *
     * @param reasoning    clinical explanation of ineligibility
     * @param appliedRules IFSO rules evaluated
     * @return a NO_APTO CandidacyEvaluationResult
     */
    public static CandidacyEvaluationResult noApto(String reasoning, List<String> appliedRules) {
        return new CandidacyEvaluationResult(
                ClinicalStatus.NO_APTO, reasoning, appliedRules, List.of(), false, null);
    }

    /**
     * Factory for a PENDIENTE result requiring physician review.
     *
     * @param reasoning              clinical explanation
     * @param appliedRules           IFSO rules evaluated
     * @param missingMandatoryStudies studies pending
     * @param reviewReason           reason physician review is required
     * @return a PENDIENTE_EVALUACION CandidacyEvaluationResult
     */
    public static CandidacyEvaluationResult pendiente(String reasoning,
                                                       List<String> appliedRules,
                                                       List<String> missingMandatoryStudies,
                                                       String reviewReason) {
        return new CandidacyEvaluationResult(
                ClinicalStatus.PENDIENTE_EVALUACION, reasoning, appliedRules,
                missingMandatoryStudies, true, reviewReason);
    }
}
