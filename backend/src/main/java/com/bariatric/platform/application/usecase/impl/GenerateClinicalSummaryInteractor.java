package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.response.ClinicalSummaryResponse;
import com.bariatric.platform.application.usecase.GenerateClinicalSummaryUseCase;
import com.bariatric.platform.domain.exception.EntityNotFoundException;
import com.bariatric.platform.domain.model.patient.Patient;
import com.bariatric.platform.domain.model.recommendation.IaRecommendation;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.AuditLogPort;
import com.bariatric.platform.domain.port.out.IaRecommendationRepository;
import com.bariatric.platform.domain.port.out.PatientRepository;
import com.bariatric.platform.domain.model.recommendation.ClinicalClassification;
import com.bariatric.platform.infrastructure.ai.ClinicalAiService;
import com.bariatric.platform.infrastructure.ai.ClinicalAiService.ClinicalSummaryResult;
import com.bariatric.platform.infrastructure.ai.PatientContextAnonymizer;
import com.bariatric.platform.infrastructure.ai.PatientContextAnonymizer.AnonymizedPatientContext;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import io.micrometer.core.annotation.Timed;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.UUID;

/**
 * Use case interactor for AI-assisted clinical summary generation.
 *
 * <p>Orchestration sequence:
 * <ol>
 *   <li>Verify tenant isolation</li>
 *   <li>Load patient aggregate from repository</li>
 *   <li>Anonymize patient context via {@link PatientContextAnonymizer}</li>
 *   <li>Invoke {@link ClinicalAiService#generateClinicalSummary}</li>
 *   <li>Persist the AI output as an {@link IaRecommendation} for audit trail</li>
 *   <li>Emit audit log entry</li>
 *   <li>Return {@link ClinicalSummaryResponse}</li>
 * </ol>
 *
 * <p>Fallback behavior: if Ollama is unavailable, returns a valid fallback response
 * with {@code aiGenerated = false}. The response is always clinically safe.
 *
 * // COMPLIANCE: GDPR Art. 22 — requiresHumanReview is always true.
 * // SECURITY: Patient data is anonymized before reaching Ollama.
 */
@Service
public class GenerateClinicalSummaryInteractor implements GenerateClinicalSummaryUseCase {

    private static final Logger log = LoggerFactory.getLogger(GenerateClinicalSummaryInteractor.class);

    private final PatientRepository patientRepository;
    private final ClinicalAiService clinicalAiService;
    private final PatientContextAnonymizer anonymizer;
    private final IaRecommendationRepository recommendationRepository;
    private final AuditLogPort auditLogPort;

    public GenerateClinicalSummaryInteractor(PatientRepository patientRepository,
                                              ClinicalAiService clinicalAiService,
                                              PatientContextAnonymizer anonymizer,
                                              IaRecommendationRepository recommendationRepository,
                                              AuditLogPort auditLogPort) {
        this.patientRepository = patientRepository;
        this.clinicalAiService = clinicalAiService;
        this.anonymizer = anonymizer;
        this.recommendationRepository = recommendationRepository;
        this.auditLogPort = auditLogPort;
    }

    @Override
    @Transactional(readOnly = true)
    @Timed(value = "bariatric.usecase.clinical.summary",
           description = "Time to generate clinical summary use case")
    public ClinicalSummaryResponse generate(PatientId patientId, TenantId clinicalCenterId) {
        UUID authenticatedUserId = extractAuthenticatedUserId();

        // SECURITY: verify tenant context
        TenantId currentTenant = TenantContextHolder.requireCurrentTenant();
        if (!currentTenant.equals(clinicalCenterId)) {
            throw new com.bariatric.platform.domain.exception.TenantAccessViolationException(
                    authenticatedUserId.toString(),
                    currentTenant.value().toString(),
                    clinicalCenterId.value().toString());
        }

        // Load and verify patient
        Patient patient = patientRepository.findById(patientId, clinicalCenterId)
                .orElseThrow(() -> new EntityNotFoundException("Patient", patientId.toString()));

        // Anonymize using simplified overload (no PHI-heavy fields needed for summary)
        // SECURITY: anonymize(Patient, String) calls anonymizeForCandidacy with safe defaults
        String sessionToken = UUID.randomUUID().toString();
        AnonymizedPatientContext context = anonymizer.anonymize(patient, sessionToken);

        // Generate AI summary
        ClinicalSummaryResult result = clinicalAiService.generateClinicalSummary(
                context, patientId, clinicalCenterId, authenticatedUserId);

        // Persist as IaRecommendation for audit trail (only when AI was actually invoked)
        UUID aiRecId = null;
        if (!result.fallbackApplied()) {
            try {
                IaRecommendation rec = IaRecommendation.create(
                        patientId, clinicalCenterId, authenticatedUserId,
                        "llama3",
                        "summary-" + patientId.value().toString().substring(0, 8),
                        result.resumenEjecutivo(),
                        ClinicalClassification.CLINICAL_SUMMARY,
                        result.confidenceScore());
                IaRecommendation saved = recommendationRepository.save(rec);
                aiRecId = saved.recommendationId().value();
            } catch (Exception e) {
                // Non-critical: summary is still returned even if persistence fails
                log.warn("[AI] Failed to persist clinical summary recommendation — {}", e.getMessage());
            }
        }

        // Audit log (no PHI)
        auditLogPort.log(authenticatedUserId, clinicalCenterId.value(),
                "CLINICAL_SUMMARY_GENERATED", "Patient", patientId.toString(),
                org.slf4j.MDC.get("ipHash"), Instant.now());

        log.info("Clinical summary: patientId={} tenantId={} aiGenerated={} confidence={}",
                patientId, clinicalCenterId, !result.fallbackApplied(), result.confidenceScore());

        String lifecycleStage = patient.lifecycleStage() != null
                ? patient.lifecycleStage().name() : "NO_DETERMINADO";

        return new ClinicalSummaryResponse(
                patientId.value(),
                clinicalCenterId.value(),
                result.resumenEjecutivo(),
                result.faseActual(),
                result.logrosPrincipales(),
                result.alertasActivas(),
                result.recomendacionesInmediatas(),
                result.proximosPasos(),
                result.confidenceScore(),
                true,        // requiresHumanReview — always true
                aiRecId,
                !result.fallbackApplied(),
                Instant.now()
        );
    }

    private UUID extractAuthenticatedUserId() {
        var authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null || !authentication.isAuthenticated()) {
            throw new IllegalStateException("No authenticated user in security context");
        }
        return UUID.fromString(authentication.getName());
    }
}
