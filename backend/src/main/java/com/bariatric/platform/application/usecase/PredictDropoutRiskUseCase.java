package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.response.DropoutRiskResponse;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.service.DropoutRiskScoringService;

/**
 * Inbound port for the patient dropout risk prediction use case.
 *
 * <p>This use case combines the deterministic {@link DropoutRiskScoringService}
 * with optional AI-generated retention strategy recommendations from Llama 3.
 *
 * <p>Triggers for invoking this use case:
 * <ul>
 *   <li>Weekly automated batch run via {@code DropoutRiskScheduler}</li>
 *   <li>On-demand by clinical staff from the patient dashboard</li>
 *   <li>After a patient misses 2 consecutive scheduled appointments</li>
 * </ul>
 *
 * <p>The deterministic score is always computed regardless of AI availability.
 * AI retention strategies are generated only for MODERATE, HIGH, and CRITICAL risk levels.
 *
 * // COMPLIANCE: GDPR Art. 22 — AI retention strategies are supplementary context
 *                for clinical staff; they do not constitute automated decisions about patients.
 */
public interface PredictDropoutRiskUseCase {

    /**
     * Predicts the dropout risk for a patient using the hybrid scoring model.
     *
     * @param patientId        the patient to assess
     * @param clinicalCenterId the tenant scope (must match the requesting user's tenant)
     * @param metrics          the patient's current engagement metrics for deterministic scoring
     * @return the dropout risk prediction result with score, level, factors, and optional AI strategies
     */
    DropoutRiskResponse predict(PatientId patientId,
                                TenantId clinicalCenterId,
                                DropoutRiskScoringService.PatientDropoutMetrics metrics);
}
