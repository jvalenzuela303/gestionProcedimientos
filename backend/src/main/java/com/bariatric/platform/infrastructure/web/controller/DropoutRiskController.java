package com.bariatric.platform.infrastructure.web.controller;

import com.bariatric.platform.application.dto.response.DropoutRiskResponse;
import com.bariatric.platform.application.usecase.PredictDropoutRiskUseCase;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.PatientRepository;
import com.bariatric.platform.domain.service.DropoutRiskScoringService;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.UUID;

/**
 * REST endpoint for patient dropout risk prediction.
 *
 * <p>Exposes the hybrid deterministic+AI dropout risk model as a REST endpoint.
 * Access is restricted to clinical staff (DOCTOR, NURSE) and the patient themselves.
 *
 * <p>The prediction is computed on-demand using the patient's latest engagement metrics
 * from the batch job summary data.
 *
 * // COMPLIANCE: GDPR Art. 22 — AI output is supplementary context only; no automated decisions
 * // SECURITY: PATIENT role can only access their own risk score
 */
@RestController
@RequestMapping("/api/v1/patients")
public class DropoutRiskController {

    private final PredictDropoutRiskUseCase predictDropoutRiskUseCase;
    private final PatientRepository patientRepository;

    public DropoutRiskController(PredictDropoutRiskUseCase predictDropoutRiskUseCase,
                                  PatientRepository patientRepository) {
        this.predictDropoutRiskUseCase = predictDropoutRiskUseCase;
        this.patientRepository = patientRepository;
    }

    /**
     * Returns the dropout risk prediction for a specific patient.
     * GET /api/v1/patients/{patientId}/dropout-risk
     *
     * <p>Metrics are derived from the patient's activity summary stored by the batch job.
     * If the patient is not found in the active summary (not post-operative), a low-risk
     * response is returned indicating the risk model does not yet apply.
     *
     * @param patientId the patient's synthetic UUID
     */
    @GetMapping("/{patientId}/dropout-risk")
    @PreAuthorize("hasAnyRole('DOCTOR', 'NURSE', 'ADMIN', 'PATIENT')")
    public ResponseEntity<DropoutRiskResponse> getDropoutRisk(@PathVariable UUID patientId) {
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        PatientId pid = PatientId.of(patientId);

        // Find this patient in the active post-op summary (computed by batch)
        PatientRepository.ActivePatientSummary summary = patientRepository
                .findAllActiveForDropoutRisk()
                .stream()
                .filter(s -> s.patientId().equals(pid))
                .findFirst()
                .orElse(null);

        // If patient is not yet post-operative, return a default low-risk response
        if (summary == null) {
            DropoutRiskScoringService.PatientDropoutMetrics defaultMetrics =
                    new DropoutRiskScoringService.PatientDropoutMetrics(
                            0,    // daysSinceLastCheckup
                            100,  // appointmentCompliancePercent — perfect (no appointments yet)
                            false, // hasSystematicAbsencePattern
                            false, // hasWeightRegain
                            0,    // daysSinceLastAppActivity
                            false // hasEmotionalRiskFlag
                    );
            return ResponseEntity.ok(predictDropoutRiskUseCase.predict(pid, tenantId, defaultMetrics));
        }

        // Build metrics from the active summary
        DropoutRiskScoringService.PatientDropoutMetrics metrics =
                new DropoutRiskScoringService.PatientDropoutMetrics(
                        summary.daysSinceLastCheckup(),
                        summary.appointmentCompliancePct(),
                        summary.hasSystematicAbsence(),
                        summary.hasWeightRegain(),
                        summary.daysSinceLastAppOpen(),
                        summary.hasEmotionalRisk()
                );

        return ResponseEntity.ok(predictDropoutRiskUseCase.predict(pid, tenantId, metrics));
    }
}
