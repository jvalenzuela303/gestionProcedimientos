package com.bariatric.platform.infrastructure.web.controller;

import com.bariatric.platform.application.dto.response.ClinicalSummaryResponse;
import com.bariatric.platform.application.usecase.GenerateClinicalSummaryUseCase;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.UUID;

/**
 * REST endpoint for AI-generated clinical summary.
 *
 * <p>Generates a structured executive summary of a patient's current clinical
 * status using the Llama 3 model. Access is restricted to clinical staff only
 * (DOCTOR, NURSE, ADMIN) — patients do not have access to AI clinical summaries
 * as these are professional clinical tools.
 *
 * <p>The endpoint always returns a valid response. If Ollama is unavailable,
 * a deterministic fallback summary is returned with {@code aiGenerated = false}.
 *
 * // COMPLIANCE: GDPR Art. 22 — AI output requires physician review; not an automated decision.
 * // SECURITY: All patient data is anonymized before AI processing.
 */
@RestController
@RequestMapping("/api/v1/patients")
public class ClinicalSummaryController {

    private final GenerateClinicalSummaryUseCase generateClinicalSummaryUseCase;

    public ClinicalSummaryController(GenerateClinicalSummaryUseCase generateClinicalSummaryUseCase) {
        this.generateClinicalSummaryUseCase = generateClinicalSummaryUseCase;
    }

    /**
     * Generates an AI-assisted clinical summary for a patient.
     * GET /api/v1/patients/{patientId}/clinical-summary
     *
     * <p>This call triggers an Ollama inference request. Response times are typically
     * 2–8 seconds depending on model load. The caller should implement a loading state.
     *
     * <p>Returns 200 with {@code aiGenerated = false} if Ollama is unavailable —
     * never returns 503 for Ollama failures (fallback is always safe).
     *
     * @param patientId the patient's synthetic UUID
     * @return AI-assisted clinical summary with confidence score and audit trail reference
     */
    @GetMapping("/{patientId}/clinical-summary")
    @PreAuthorize("hasAnyRole('DOCTOR', 'NURSE', 'ADMIN')")
    public ResponseEntity<ClinicalSummaryResponse> getClinicalSummary(
            @PathVariable UUID patientId) {

        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        PatientId pid = PatientId.of(patientId);

        ClinicalSummaryResponse response =
                generateClinicalSummaryUseCase.generate(pid, tenantId);

        return ResponseEntity.ok(response);
    }
}
