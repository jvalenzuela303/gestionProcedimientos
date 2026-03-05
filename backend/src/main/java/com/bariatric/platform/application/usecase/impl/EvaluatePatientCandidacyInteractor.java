package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.response.CandidacyEvaluationResponse;
import com.bariatric.platform.application.usecase.EvaluatePatientCandidacyUseCase;
import com.bariatric.platform.domain.exception.EntityNotFoundException;
import com.bariatric.platform.domain.model.patient.CandidacyStatus;
import com.bariatric.platform.domain.model.patient.Patient;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.AuditLogPort;
import com.bariatric.platform.domain.port.out.PatientRepository;
import com.bariatric.platform.domain.service.CandidacyEvaluationService;
import com.bariatric.platform.infrastructure.ai.HybridDecisionEngine;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import io.micrometer.core.annotation.Timed;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.slf4j.MDC;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * Use case interactor for bariatric surgical candidacy evaluation with Phase 3 AI augmentation.
 *
 * <p>Orchestration sequence:
 * <ol>
 *   <li>Verify tenant isolation — JWT tenant must match requested clinicalCenterId</li>
 *   <li>Load patient aggregate from repository (tenant-scoped query)</li>
 *   <li>Pass to {@link HybridDecisionEngine}: contraindication check → IFSO rules → optional AI</li>
 *   <li>Run deterministic IFSO evaluation via {@link CandidacyEvaluationService}</li>
 *   <li>Persist updated candidacy status on patient aggregate</li>
 *   <li>Create audit log entry (write-only, append)</li>
 *   <li>Return {@link CandidacyEvaluationResponse} with AI fields populated</li>
 * </ol>
 *
 * <p>Fallback behavior: if Ollama is unavailable or the circuit breaker is open,
 * {@code HybridDecisionEngine} returns a deterministic-only result with
 * {@code aiEnhanced=false}. The evaluation is still clinically complete and valid.
 *
 * // COMPLIANCE: GDPR Art. 22 — No automated clinical decision is made.
 *                The candidacy status is derived from explicit IFSO 2022 rules.
 *                AI output requires physician review before clinical use (reviewedByDoctor flag).
 * // SECURITY: The clinical context passed to the AI engine is assembled from
 *              de-identified fields only by PatientContextAnonymizer.
 *              No tokenized PII fields are passed to Ollama.
 */
@Service
public class EvaluatePatientCandidacyInteractor implements EvaluatePatientCandidacyUseCase {

    private static final Logger log = LoggerFactory.getLogger(EvaluatePatientCandidacyInteractor.class);

    private final PatientRepository patientRepository;
    private final CandidacyEvaluationService candidacyEvaluationService;
    private final HybridDecisionEngine hybridDecisionEngine;
    private final AuditLogPort auditLogPort;

    public EvaluatePatientCandidacyInteractor(PatientRepository patientRepository,
                                               CandidacyEvaluationService candidacyEvaluationService,
                                               HybridDecisionEngine hybridDecisionEngine,
                                               AuditLogPort auditLogPort) {
        this.patientRepository = patientRepository;
        this.candidacyEvaluationService = candidacyEvaluationService;
        this.hybridDecisionEngine = hybridDecisionEngine;
        this.auditLogPort = auditLogPort;
    }

    /**
     * Evaluates and persists the bariatric surgical candidacy status for a patient
     * using IFSO 2022 deterministic rules only (no AI assistance).
     *
     * <p>This method delegates to {@link #evaluateWithAiOption} with {@code useAiAssist=false}.
     *
     * @param patientId        the patient to evaluate
     * @param clinicalCenterId the tenant scope
     * @return the candidacy evaluation result
     */
    @Override
    @Transactional
    @Timed(value = "bariatric.usecase.evaluate.candidacy",
           description = "Time to execute candidacy evaluation use case (deterministic)")
    public CandidacyEvaluationResponse evaluate(PatientId patientId, TenantId clinicalCenterId) {
        return evaluateWithAiOption(patientId, clinicalCenterId, false);
    }

    /**
     * Evaluates and persists bariatric surgical candidacy with optional AI augmentation.
     *
     * <p>When {@code useAiAssist=true}:
     * <ol>
     *   <li>The HybridDecisionEngine anonymizes patient data and calls Ollama</li>
     *   <li>AI results are cross-validated against deterministic IFSO rules</li>
     *   <li>Any AI/deterministic discrepancy escalates to PENDIENTE + requiresHumanReview</li>
     * </ol>
     *
     * @param patientId        the patient to evaluate
     * @param clinicalCenterId the tenant scope
     * @param useAiAssist      whether to request AI recommendation from Llama 3
     * @return the candidacy evaluation result with optional AI recommendation
     */
    @Transactional
    @Timed(value = "bariatric.usecase.evaluate.candidacy.ai",
           description = "Time to execute candidacy evaluation with AI augmentation")
    public CandidacyEvaluationResponse evaluateWithAiOption(PatientId patientId,
                                                              TenantId clinicalCenterId,
                                                              boolean useAiAssist) {
        UUID authenticatedUserId = extractAuthenticatedUserId();

        // SECURITY: Verify current tenant matches the requested tenant before any data access
        TenantId currentTenant = TenantContextHolder.requireCurrentTenant();
        if (!currentTenant.equals(clinicalCenterId)) {
            log.warn("Tenant mismatch in candidacy evaluation: requested={} current={}",
                    clinicalCenterId, currentTenant);
            throw new com.bariatric.platform.domain.exception.TenantAccessViolationException(
                    authenticatedUserId.toString(),
                    currentTenant.value().toString(),
                    clinicalCenterId.value().toString());
        }

        // Load patient with tenant isolation — the repository enforces clinical_center_id filter
        Patient patient = patientRepository.findById(patientId, clinicalCenterId)
                .orElseThrow(() -> new EntityNotFoundException("Patient", patientId.toString()));

        // Run the hybrid decision engine
        // This performs: (1) contraindication hard-stops, (2) IFSO evaluation,
        // (3) optional Ollama AI enrichment, (4) discrepancy resolution
        HybridDecisionEngine.HybridDecisionResult hybridResult =
                hybridDecisionEngine.evaluate(patient, useAiAssist);

        // If the engine returned NO_APTO due to a hard-stop contraindication,
        // find the triggered rule and return immediately without IFSO evaluation
        if ("NO_APTO".equals(hybridResult.getStatus()) && !hybridResult.getDeterministicOverrides().isEmpty()) {
            String contraindicationRule = hybridResult.getDeterministicOverrides().get(0);

            // COMPLIANCE: HIPAA §164.312(b) - Audit every contraindication event
            auditLogPort.log(authenticatedUserId, clinicalCenterId.value(),
                    "CANDIDACY_CONTRAINDICATED", "Patient", patientId.toString(),
                    MDC.get("ipHash"), Instant.now());

            return CandidacyEvaluationResponse.contraindicated(
                    patientId.toString(),
                    contraindicationRule,
                    hybridResult.getReasoning());
        }

        // Run deterministic IFSO 2022 candidacy evaluation and persist the updated status
        CandidacyStatus candidacyStatus = candidacyEvaluationService.evaluate(patient);

        // Persist updated candidacy status on the patient aggregate
        Patient updatedPatient = patient.withCandidacyStatus(candidacyStatus);
        patientRepository.save(updatedPatient);

        // COMPLIANCE: HIPAA §164.312(b) - Audit every candidacy evaluation
        auditLogPort.log(authenticatedUserId, clinicalCenterId.value(),
                "CANDIDACY_EVALUATED", "Patient", patientId.toString(),
                MDC.get("ipHash"), Instant.now());

        log.info("Candidacy evaluation completed: patientId={} tenantId={} status={} aiUsed={}",
                patientId, clinicalCenterId, candidacyStatus.getClass().getSimpleName(),
                hybridResult.isAiEnhanced());

        // Build response from deterministic result + AI augmentation metadata
        return buildResponse(patient, candidacyStatus, hybridResult);
    }

    // -------------------------------------------------------------------------
    // Private helpers
    // -------------------------------------------------------------------------

    /**
     * Constructs the response DTO from domain results and HybridDecisionResult.
     *
     * <p>The AI model version and confidence are surfaced from the hybrid result
     * when AI was used, so the client can display the AI contribution context.
     *
     * @param patient       the evaluated patient
     * @param candidacyStatus the IFSO determination (sealed hierarchy)
     * @param hybridResult  the full hybrid engine result (contains AI metadata)
     * @return populated CandidacyEvaluationResponse
     */
    private CandidacyEvaluationResponse buildResponse(Patient patient,
                                                        CandidacyStatus candidacyStatus,
                                                        HybridDecisionEngine.HybridDecisionResult hybridResult) {
        var bmi = patient.anthropometric().bmi();
        String bmiCategory = determineBmiCategory(bmi.doubleValue());
        String patientIdStr = patient.id().toString();
        boolean hasComorbidity = patient.hasQualifyingComorbidity();
        boolean aiUsed = hybridResult.isAiEnhanced();

        if (aiUsed) {
            // AI was used — return AI-augmented response including model metadata
            return switch (candidacyStatus) {
                case CandidacyStatus.NotEligible ne -> CandidacyEvaluationResponse.notEligible(
                        patientIdStr, bmi, ne.reason());
                case CandidacyStatus.Pending p -> CandidacyEvaluationResponse.pendingWithAi(
                        patientIdStr, bmi, bmiCategory, p.pendingItems(), hasComorbidity,
                        null, // AI recommendation UUID stored separately in IaRecommendation
                        hybridResult.getConfidenceScore(),
                        hybridResult.getAiModelVersion());
                default -> CandidacyEvaluationResponse.pending(
                        patientIdStr, bmi, bmiCategory, List.of(), hasComorbidity);
            };
        } else {
            // No AI — deterministic only
            return switch (candidacyStatus) {
                case CandidacyStatus.NotEligible ne -> CandidacyEvaluationResponse.notEligible(
                        patientIdStr, bmi, ne.reason());
                case CandidacyStatus.Pending p -> CandidacyEvaluationResponse.pending(
                        patientIdStr, bmi, bmiCategory, p.pendingItems(), hasComorbidity);
                default -> CandidacyEvaluationResponse.pending(
                        patientIdStr, bmi, bmiCategory, List.of(), hasComorbidity);
            };
        }
    }

    /**
     * Categorizes a BMI value into a clinical label aligned with IFSO 2022 thresholds.
     *
     * @param bmi the numeric BMI value
     * @return IFSO-aligned BMI category string
     */
    private String determineBmiCategory(double bmi) {
        if (bmi < 30.0) return "BELOW_THRESHOLD";
        if (bmi < 35.0) return "EXCEPTIONAL_RANGE_30_35";
        if (bmi < 40.0) return "BORDERLINE_RANGE_35_40";
        return "ABSOLUTE_INDICATION_40_PLUS";
    }

    /**
     * Extracts the authenticated user's UUID from the Spring Security context.
     *
     * @return the authenticated user's UUID
     * @throws IllegalStateException if no authenticated user is present
     */
    private UUID extractAuthenticatedUserId() {
        var authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null || !authentication.isAuthenticated()) {
            throw new IllegalStateException("No authenticated user in security context");
        }
        return UUID.fromString(authentication.getName());
    }
}
