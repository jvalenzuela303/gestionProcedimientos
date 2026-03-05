package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.response.ClinicalSummaryResponse;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

/**
 * Inbound port for the AI-generated clinical summary use case.
 *
 * <p>Generates a structured executive summary of a patient's current clinical
 * status using the Llama 3 model via Ollama. The summary integrates:
 * <ul>
 *   <li>Current anthropometric status (BMI, weight trend)</li>
 *   <li>Active comorbidities and their clinical trajectory</li>
 *   <li>Program phase and milestone achievements</li>
 *   <li>Active clinical alerts requiring physician attention</li>
 *   <li>Prioritized next steps for the multidisciplinary team</li>
 * </ul>
 *
 * <p>This use case always returns a clinically valid response. If Ollama is
 * unavailable, a deterministic fallback summary is returned with
 * {@code aiGenerated = false}.
 *
 * // COMPLIANCE: GDPR Art. 22 — The AI summary is supplementary clinical context.
 *                It does not constitute an automated clinical decision.
 *                The {@code requiresHumanReview} field is always {@code true}.
 * // SECURITY: All patient data is anonymized through PatientContextAnonymizer
 *              before being sent to the Ollama inference endpoint.
 */
public interface GenerateClinicalSummaryUseCase {

    /**
     * Generates an AI-assisted clinical summary for the specified patient.
     *
     * @param patientId        the patient to summarize
     * @param clinicalCenterId the tenant scope (must match the requesting user's tenant)
     * @return a structured clinical summary; never null
     */
    ClinicalSummaryResponse generate(PatientId patientId, TenantId clinicalCenterId);
}
