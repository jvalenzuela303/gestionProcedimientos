package com.bariatric.platform.domain.model.shared;

/**
 * Enumeration of possible clinical status outcomes from the candidacy evaluation engine.
 *
 * <p>Used internally by the {@code HybridDecisionEngine} and {@code CandidacyEvaluationService}
 * to communicate intermediate evaluation state before it is mapped to the domain's
 * sealed {@code CandidacyStatus} hierarchy.
 *
 * <p>Clinical meaning:
 * <ul>
 *   <li>{@code APTO} — patient meets IFSO 2022 criteria; workup items may still be pending</li>
 *   <li>{@code NO_APTO} — patient does not meet IFSO criteria or has an absolute contraindication</li>
 *   <li>{@code PENDIENTE_EVALUACION} — clinical team review required before a determination
 *       can be made (e.g., AI/deterministic discrepancy, missing studies, borderline presentation)</li>
 * </ul>
 */
public enum ClinicalStatus {

    /**
     * Patient meets IFSO 2022 bariatric surgical candidacy criteria.
     * Pre-operative workup must be completed before surgery scheduling.
     */
    APTO,

    /**
     * Patient does not meet IFSO 2022 criteria or an absolute contraindication is present.
     * A new evaluation may be requested once disqualifying conditions are resolved.
     */
    NO_APTO,

    /**
     * Evaluation is inconclusive and requires physician review.
     * Triggered by: AI/deterministic discrepancy, low AI confidence, borderline BMI presentation,
     * or a hard-stop rule that requires specialist confirmation before final determination.
     */
    PENDIENTE_EVALUACION
}
