package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.response.DropoutRiskResponse;
import com.bariatric.platform.application.usecase.PredictDropoutRiskUseCase;
import com.bariatric.platform.domain.exception.EntityNotFoundException;
import com.bariatric.platform.domain.model.patient.Patient;
import com.bariatric.platform.domain.model.recommendation.IaRecommendation;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.AuditLogPort;
import com.bariatric.platform.domain.port.out.PatientRepository;
import com.bariatric.platform.domain.service.DropoutRiskScoringService;
import com.bariatric.platform.infrastructure.ai.ClinicalAiService;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import io.micrometer.core.annotation.Timed;
import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.MeterRegistry;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.UUID;

/**
 * Use case interactor for patient dropout risk prediction.
 *
 * <p>Orchestration sequence:
 * <ol>
 *   <li>Validate tenant context for the requesting user</li>
 *   <li>Load patient to verify existence and tenant ownership</li>
 *   <li>Build the metricsContext string (de-identified) for AI analysis</li>
 *   <li>Invoke ClinicalAiService for hybrid scoring + optional AI retention strategies</li>
 *   <li>Emit Micrometer counter for risk level distribution tracking</li>
 *   <li>Create audit log for the prediction event</li>
 *   <li>Return DropoutRiskResponse</li>
 * </ol>
 *
 * // SECURITY: The metricsContext assembled for AI processing contains NO PHI —
 *              only behavioral metrics (days, percentages, boolean flags).
 */
@Service
public class PredictDropoutRiskInteractor implements PredictDropoutRiskUseCase {

    private static final Logger log = LoggerFactory.getLogger(PredictDropoutRiskInteractor.class);

    private final PatientRepository patientRepository;
    private final ClinicalAiService clinicalAiService;
    private final AuditLogPort auditLogPort;
    private final Counter dropoutPredictionCounter;

    public PredictDropoutRiskInteractor(PatientRepository patientRepository,
                                         ClinicalAiService clinicalAiService,
                                         AuditLogPort auditLogPort,
                                         MeterRegistry meterRegistry) {
        this.patientRepository = patientRepository;
        this.clinicalAiService = clinicalAiService;
        this.auditLogPort = auditLogPort;
        this.dropoutPredictionCounter = Counter.builder("bariatric.dropout.predictions.total")
                .description("Total dropout risk predictions executed")
                .tag("component", "dropout_risk")
                .register(meterRegistry);
    }

    /**
     * {@inheritDoc}
     *
     * <p>If Ollama is unavailable or the risk level is LOW, the deterministic score
     * is returned without AI augmentation. The response is always clinically valid
     * regardless of AI availability.
     */
    @Override
    @Transactional(readOnly = true)
    @Timed(value = "bariatric.usecase.predict.dropout",
           description = "Time to execute dropout risk prediction use case")
    public DropoutRiskResponse predict(PatientId patientId,
                                       TenantId clinicalCenterId,
                                       DropoutRiskScoringService.PatientDropoutMetrics metrics) {
        UUID authenticatedUserId = extractAuthenticatedUserId();

        // SECURITY: Verify tenant context
        TenantId currentTenant = TenantContextHolder.requireCurrentTenant();
        if (!currentTenant.equals(clinicalCenterId)) {
            throw new com.bariatric.platform.domain.exception.TenantAccessViolationException(
                    authenticatedUserId.toString(),
                    currentTenant.value().toString(),
                    clinicalCenterId.value().toString());
        }

        // Verify patient exists in this tenant
        Patient patient = patientRepository.findById(patientId, clinicalCenterId)
                .orElseThrow(() -> new EntityNotFoundException("Patient", patientId.toString()));

        // Build de-identified metrics context for AI
        // SECURITY: Only behavioral metrics, NO PHI
        String metricsContext = buildMetricsContext(metrics, patient);

        // Run hybrid dropout prediction
        ClinicalAiService.DropoutRiskPrediction prediction = clinicalAiService.predictDropoutRisk(
                metrics, metricsContext, patientId, clinicalCenterId,
                authenticatedUserId, patientId.value());

        dropoutPredictionCounter.increment();

        // Audit the prediction event (no PHI logged)
        auditLogPort.log(authenticatedUserId, clinicalCenterId.value(),
                "DROPOUT_RISK_PREDICTED", "Patient", patientId.toString(),
                org.slf4j.MDC.get("ipHash"), Instant.now());

        log.info("Dropout risk prediction: patientId={} tenantId={} score={} riskLevel={} aiUsed={}",
                patientId, clinicalCenterId,
                prediction.deterministicResult().score(),
                prediction.deterministicResult().riskLevel(),
                prediction.hasAiAugmentation());

        return buildResponse(patientId, clinicalCenterId, prediction);
    }

    // -------------------------------------------------------------------------
    // Private helpers
    // -------------------------------------------------------------------------

    /**
     * Builds the de-identified metrics context string for AI dropout risk analysis.
     *
     * <p>Uses only behavioral indicators expressed as relative values — no absolute
     * dates, no patient names, no identifying information.
     *
     * // SECURITY: This method is the PHI-exclusion gate for AI risk analysis.
     *
     * @param metrics the patient engagement metrics
     * @param patient the patient (used only for clinical stage — not PHI)
     * @return de-identified context string
     */
    private String buildMetricsContext(DropoutRiskScoringService.PatientDropoutMetrics metrics,
                                        Patient patient) {
        StringBuilder ctx = new StringBuilder();
        ctx.append("DIAS_SIN_CONTROL: ").append(metrics.daysSinceLastCheckup()).append("\n");
        ctx.append("CUMPLIMIENTO_CITAS_PORCENTAJE: ")
           .append(String.format("%.1f", metrics.appointmentCompliancePercent())).append("\n");
        ctx.append("PATRON_AUSENCIA_SISTEMATICA: ")
           .append(metrics.hasSystematicAbsencePattern() ? "SI" : "NO").append("\n");
        ctx.append("REBOTE_PESO: ")
           .append(metrics.hasWeightRegain() ? "SI" : "NO").append("\n");
        ctx.append("DIAS_SIN_APP: ").append(metrics.daysSinceLastAppActivity()).append("\n");
        ctx.append("RIESGO_EMOCIONAL_ACTIVO: ")
           .append(metrics.hasEmotionalRiskFlag() ? "SI" : "NO").append("\n");
        ctx.append("ETAPA_CICLO_VIDA: ").append(patient.lifecycleStage().name()).append("\n");
        return ctx.toString();
    }

    /**
     * Constructs the DropoutRiskResponse from the hybrid prediction result.
     *
     * @param patientId    the patient UUID
     * @param tenantId     the clinical center UUID
     * @param prediction   the hybrid prediction result
     * @return populated DropoutRiskResponse
     */
    private DropoutRiskResponse buildResponse(PatientId patientId,
                                               TenantId tenantId,
                                               ClinicalAiService.DropoutRiskPrediction prediction) {
        DropoutRiskScoringService.DropoutRiskResult det = prediction.deterministicResult();

        if (prediction.hasAiAugmentation()) {
            IaRecommendation aiRec = prediction.aiRecommendation();
            return DropoutRiskResponse.withAiRecommendation(
                    patientId.value(),
                    tenantId.value(),
                    det.score(),
                    det.riskLevel().name(),
                    det.activeFactors(),
                    aiRec.recommendationId().value());
        } else {
            if (det.riskLevel() == DropoutRiskScoringService.RiskLevel.LOW) {
                return DropoutRiskResponse.lowRisk(
                        patientId.value(), tenantId.value(), det.score(), det.activeFactors());
            }
            return new DropoutRiskResponse(
                    patientId.value(), tenantId.value(),
                    det.score(), det.riskLevel().name(),
                    det.activeFactors(), null, null, false, Instant.now());
        }
    }

    /**
     * Extracts the authenticated user's UUID from the Spring Security context.
     *
     * @return the authenticated user's UUID
     */
    private UUID extractAuthenticatedUserId() {
        var authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null || !authentication.isAuthenticated()) {
            throw new IllegalStateException("No authenticated user in security context");
        }
        return UUID.fromString(authentication.getName());
    }
}
