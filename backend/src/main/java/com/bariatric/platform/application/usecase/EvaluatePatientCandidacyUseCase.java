package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.response.CandidacyEvaluationResponse;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

/**
 * Inbound port for the patient surgical candidacy evaluation use case.
 *
 * <p>This use case triggers the IFSO 2022 evaluation logic on a patient's current
 * anthropometric data and comorbidity profile. The result is persisted to the
 * patient aggregate and returned for clinical review.
 *
 * <p>Evaluation can be triggered:
 * <ul>
 *   <li>Immediately after patient registration (initial screening)</li>
 *   <li>After updating anthropometric data (re-evaluation)</li>
 *   <li>After adding new comorbidities to the patient profile</li>
 * </ul>
 *
 * // COMPLIANCE: AI recommendations and eligibility decisions require physician review
 */
public interface EvaluatePatientCandidacyUseCase {

    /**
     * Evaluates and persists the bariatric surgical candidacy status for a patient
     * according to IFSO 2022 guidelines.
     *
     * @param patientId        the patient to evaluate
     * @param clinicalCenterId the tenant scope (must match the requesting user's tenant)
     * @return the candidacy evaluation result with required workup items (if any)
     */
    CandidacyEvaluationResponse evaluate(PatientId patientId, TenantId clinicalCenterId);
}
