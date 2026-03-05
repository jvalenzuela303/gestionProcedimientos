package com.bariatric.platform.infrastructure.ai;

import com.bariatric.platform.domain.model.recommendation.ClinicalClassification;
import com.bariatric.platform.domain.model.recommendation.IaRecommendation;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.IaRecommendationRepository;
import com.bariatric.platform.domain.port.out.OllamaPort;
import com.bariatric.platform.domain.service.DropoutRiskScoringService;
import com.bariatric.platform.infrastructure.ai.PatientContextAnonymizer.AnonymizedPatientContext;
import com.bariatric.platform.infrastructure.ai.PatientContextAnonymizer.AnonymizedPostOpContext;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import io.micrometer.core.annotation.Timed;
import io.micrometer.core.instrument.MeterRegistry;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.stereotype.Service;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

/**
 * Orchestrator for all clinical AI functions in the bariatric platform.
 *
 * <p>This service coordinates the full AI-assisted clinical pipeline:
 * <ol>
 *   <li>Validates that anonymization has been performed ({@code anonymizationVerified = true})</li>
 *   <li>Constructs system prompts appropriate to the evaluation type</li>
 *   <li>Invokes the Ollama AI engine via {@link OllamaPort}</li>
 *   <li>Parses and validates the JSON response from Ollama</li>
 *   <li>Applies {@code requires_human_review} escalation based on confidence thresholds</li>
 *   <li>Handles Ollama unavailability with a deterministic fallback</li>
 *   <li>Calls {@link AiAuditService} pre- and post-inference for every call</li>
 * </ol>
 *
 * <p>System prompt strategy: prompts are embedded inline in this service as string constants
 * sourced from the markdown files in {@code /ai/prompts/}. A future improvement would load
 * them from disk at startup to allow hot-reloading without redeployment.
 *
 * <p>Fallback behavior (Ollama unavailable or circuit breaker OPEN):
 * <ul>
 *   <li>Returns a {@link CandidacyAiResult} with {@code confidence_score = 0.0},
 *       {@code estado_candidatura = PENDIENTE_EVALUACION}, and
 *       {@code requires_human_review = true}</li>
 *   <li>Records the fallback event via {@link AiAuditService#recordFallback}</li>
 *   <li>The calling layer (HybridDecisionEngine) applies deterministic rules
 *       and returns a valid clinical result regardless</li>
 * </ul>
 *
 * // SECURITY: This service never receives or processes raw PHI. All input must have
 *              passed through PatientContextAnonymizer with anonymizationVerified = true.
 * // COMPLIANCE: HIPAA §164.312(e)(1) — all AI inference is localhost-bound via OllamaPort.
 */
@Service
public class ClinicalAiService {

    private static final Logger log = LoggerFactory.getLogger(ClinicalAiService.class);

    // Token limits for each evaluation type
    private static final int CANDIDACY_MAX_TOKENS    = 1024;
    private static final int POSTOP_RISK_MAX_TOKENS  = 1024;
    private static final int DROPOUT_RISK_MAX_TOKENS = 700;
    private static final int SUMMARY_MAX_TOKENS      = 1200;
    private static final int GAMIFICATION_MAX_TOKENS = 600;

    // Minimum confidence threshold for automatic escalation to human review
    private static final double CONFIDENCE_HUMAN_REVIEW_THRESHOLD = 0.6;

    // System prompt header injected into all clinical prompts
    private static final String JSON_OUTPUT_INSTRUCTION =
            "\n\nIMPORTANTE: Responde ÚNICAMENTE con un objeto JSON válido. " +
            "Sin texto antes ni después del JSON. Sin bloques markdown. Sin comentarios en el JSON.";

    private final OllamaPort ollamaPort;
    private final PatientContextAnonymizer anonymizer;
    private final IaRecommendationRepository recommendationRepository;
    private final AiAuditService aiAuditService;
    private final ObjectMapper objectMapper;
    private final MeterRegistry meterRegistry;

    // HybridDecisionEngine and DropoutRiskScoringService are optional dependencies
    // (may not exist if modules are not yet implemented)
    private final DropoutRiskScoringService dropoutRiskScoringService;

    public ClinicalAiService(
            OllamaPort ollamaPort,
            PatientContextAnonymizer anonymizer,
            IaRecommendationRepository recommendationRepository,
            AiAuditService aiAuditService,
            @Qualifier("ollamaObjectMapper") ObjectMapper objectMapper,
            MeterRegistry meterRegistry,
            DropoutRiskScoringService dropoutRiskScoringService) {

        this.ollamaPort = ollamaPort;
        this.anonymizer = anonymizer;
        this.recommendationRepository = recommendationRepository;
        this.aiAuditService = aiAuditService;
        this.objectMapper = objectMapper;
        this.meterRegistry = meterRegistry;
        this.dropoutRiskScoringService = dropoutRiskScoringService;
    }

    // =========================================================================
    // Primary Clinical API — Typed Context Methods
    // =========================================================================

    /**
     * Evaluates surgical candidacy for a patient using Llama 3 via Ollama.
     *
     * <p>The input context MUST have {@code anonymizationVerified = true} (set by
     * {@link PatientContextAnonymizer}). If not, a fallback result is returned immediately
     * without calling Ollama.
     *
     * <p>The method:
     * <ol>
     *   <li>Serializes the anonymized context to JSON as the user message</li>
     *   <li>Prepends the candidacy system prompt</li>
     *   <li>Calls OllamaPort.generateRecommendation</li>
     *   <li>Parses the JSON response into CandidacyAiResult</li>
     *   <li>Applies confidence threshold escalation (< 0.6 → requires_human_review = true)</li>
     * </ol>
     *
     * @param context          anonymized patient context from PatientContextAnonymizer
     * @param patientId        domain PatientId for audit persistence
     * @param tenantId         clinical center tenant context
     * @param doctorId         UUID of the requesting physician
     * @return CandidacyAiResult with AI analysis or deterministic fallback
     */
    @Timed(value = "bariatric.ai.candidacy.evaluation",
           description = "Time to evaluate surgical candidacy with AI")
    public CandidacyAiResult evaluateSurgicalCandidacy(AnonymizedPatientContext context,
                                                        PatientId patientId,
                                                        TenantId tenantId,
                                                        UUID doctorId) {

        // Security gate: never call Ollama without verified anonymization
        if (!context.anonymizationVerified()) {
            log.error("[SECURITY] Candidacy evaluation rejected — anonymizationVerified is false. " +
                    "patientToken={}", context.patientToken());
            return CandidacyAiResult.fallback(context.patientToken(),
                    "anonymization_verification_failed");
        }

        if (!ollamaPort.isAvailable()) {
            aiAuditService.recordFallback(context.patientToken(),
                    ClinicalClassification.SURGICAL_CANDIDACY, "Ollama unavailable");
            return CandidacyAiResult.fallback(context.patientToken(), "ollama_unavailable");
        }

        String userMessageJson = serializeContextToJson(context);
        if (userMessageJson == null) {
            return CandidacyAiResult.fallback(context.patientToken(), "context_serialization_failed");
        }

        String fullPrompt = buildCandidacySystemPrompt() + JSON_OUTPUT_INSTRUCTION
                + "\n\n---\nDATOS DEL PACIENTE:\n" + userMessageJson;

        String promptHash = AiAuditService.sha256(fullPrompt);
        String modelVersion = ollamaPort.getCurrentModelVersion();

        String auditId = aiAuditService.recordPreInference(
                context.patientToken(), tenantId, doctorId,
                ClinicalClassification.SURGICAL_CANDIDACY, promptHash, modelVersion);

        long start = System.currentTimeMillis();
        try {
            String rawOutput = ollamaPort.generateRecommendation(
                    fullPrompt, ClinicalClassification.SURGICAL_CANDIDACY, CANDIDACY_MAX_TOKENS);

            long durationMs = System.currentTimeMillis() - start;

            CandidacyAiResult result = parseCandidacyResponse(rawOutput, context.patientToken());

            // Enforce confidence threshold escalation
            if (result.confidenceScore() < CONFIDENCE_HUMAN_REVIEW_THRESHOLD) {
                result = result.withRequiresHumanReview(true);
            }

            aiAuditService.recordPostInference(
                    auditId, patientId, rawOutput, result.confidenceScore(), durationMs);

            meterRegistry.counter("bariatric.ai.candidacy.completed",
                    "estado", result.estadoCandidatura(),
                    "model", modelVersion).increment();

            log.info("[AI] Candidacy evaluation complete — token={} estado={} confidence={} durationMs={}",
                    context.patientToken(), result.estadoCandidatura(),
                    result.confidenceScore(), durationMs);

            return result;

        } catch (OllamaPort.OllamaUnavailableException e) {
            long durationMs = System.currentTimeMillis() - start;
            log.warn("[AI] Candidacy evaluation fallback — token={} reason={}",
                    context.patientToken(), e.getMessage());
            aiAuditService.recordFallback(context.patientToken(),
                    ClinicalClassification.SURGICAL_CANDIDACY, e.getMessage());
            meterRegistry.counter("bariatric.ai.candidacy.fallback").increment();
            return CandidacyAiResult.fallback(context.patientToken(), e.getMessage());
        }
    }

    /**
     * Detects postoperative risks for a patient at a follow-up milestone.
     *
     * <p>The input context MUST have {@code anonymizationVerified = true}.
     * On fallback, returns a {@link PostOpRiskResult} with nivel_alerta = BAJO and
     * requires_human_review = true to flag that no AI analysis was performed.
     *
     * @param context   anonymized postoperative context from PatientContextAnonymizer
     * @param patientId domain PatientId for audit persistence
     * @param tenantId  clinical center tenant context
     * @param doctorId  UUID of the requesting physician
     * @return PostOpRiskResult with detected alerts or deterministic fallback
     */
    @Timed(value = "bariatric.ai.postop.risk",
           description = "Time to detect post-operative risks with AI")
    public PostOpRiskResult detectPostOpRisks(AnonymizedPostOpContext context,
                                               PatientId patientId,
                                               TenantId tenantId,
                                               UUID doctorId) {

        if (!context.anonymizationVerified()) {
            log.error("[SECURITY] PostOp risk detection rejected — anonymizationVerified is false. " +
                    "patientToken={}", context.patientToken());
            return PostOpRiskResult.fallback(context.patientToken(),
                    "anonymization_verification_failed");
        }

        if (!ollamaPort.isAvailable()) {
            aiAuditService.recordFallback(context.patientToken(),
                    ClinicalClassification.POSTOP_RISK_DETECTION, "Ollama unavailable");
            return PostOpRiskResult.fallback(context.patientToken(), "ollama_unavailable");
        }

        String userMessageJson = serializeContextToJson(context);
        if (userMessageJson == null) {
            return PostOpRiskResult.fallback(context.patientToken(), "context_serialization_failed");
        }

        String fullPrompt = buildPostOpRiskSystemPrompt() + JSON_OUTPUT_INSTRUCTION
                + "\n\n---\nDATOS POSTOPERATORIOS DEL PACIENTE:\n" + userMessageJson;

        String promptHash = AiAuditService.sha256(fullPrompt);
        String modelVersion = ollamaPort.getCurrentModelVersion();

        String auditId = aiAuditService.recordPreInference(
                context.patientToken(), tenantId, doctorId,
                ClinicalClassification.POSTOP_RISK_DETECTION, promptHash, modelVersion);

        long start = System.currentTimeMillis();
        try {
            String rawOutput = ollamaPort.generateRecommendation(
                    fullPrompt, ClinicalClassification.POSTOP_RISK_DETECTION, POSTOP_RISK_MAX_TOKENS);

            long durationMs = System.currentTimeMillis() - start;

            PostOpRiskResult result = parsePostOpRiskResponse(rawOutput, context.patientToken());

            if (result.confidenceScore() < CONFIDENCE_HUMAN_REVIEW_THRESHOLD) {
                result = result.withRequiresHumanReview(true);
            }

            aiAuditService.recordPostInference(
                    auditId, patientId, rawOutput, result.confidenceScore(), durationMs);

            meterRegistry.counter("bariatric.ai.postop.completed",
                    "nivel_alerta", result.nivelAlerta(),
                    "model", modelVersion).increment();

            log.info("[AI] PostOp risk detection complete — token={} nivel={} alerts={} durationMs={}",
                    context.patientToken(), result.nivelAlerta(),
                    result.alertasDetectadas().size(), durationMs);

            return result;

        } catch (OllamaPort.OllamaUnavailableException e) {
            long durationMs = System.currentTimeMillis() - start;
            log.warn("[AI] PostOp risk detection fallback — token={} reason={}",
                    context.patientToken(), e.getMessage());
            aiAuditService.recordFallback(context.patientToken(),
                    ClinicalClassification.POSTOP_RISK_DETECTION, e.getMessage());
            meterRegistry.counter("bariatric.ai.postop.fallback").increment();
            return PostOpRiskResult.fallback(context.patientToken(), e.getMessage());
        }
    }

    // =========================================================================
    // Legacy String-Context API (backward compatibility with HybridDecisionEngine)
    // =========================================================================

    /**
     * Delegates candidacy evaluation using pre-anonymized string context.
     * Used by HybridDecisionEngine which builds the prompt string directly.
     *
     * @param anonymizedContext pre-anonymized context string
     * @param patientId         domain PatientId
     * @param tenantId          tenant context
     * @param doctorId          requesting physician
     * @param patientUuid       patient UUID for token generation
     * @param useAiAssist       whether to use AI (if false, returns null)
     * @return raw AI output string or null if AI unavailable/disabled
     */
    @Timed(value = "bariatric.ai.candidacy.evaluation",
           description = "Time to evaluate surgical candidacy")
    public String evaluateCandidacyRaw(String anonymizedContext,
                                        PatientId patientId,
                                        TenantId tenantId,
                                        UUID doctorId,
                                        UUID patientUuid,
                                        boolean useAiAssist) {

        if (!useAiAssist || !ollamaPort.isAvailable()) {
            if (!useAiAssist) log.debug("[AI] AI assist disabled for candidacy evaluation");
            else aiAuditService.logAiFallback(ClinicalClassification.SURGICAL_CANDIDACY,
                    "Ollama unavailable", tenantId);
            return null;
        }

        try {
            String scrubbed = anonymizer.anonymizeStructured(anonymizedContext);
            String promptHash = AiAuditService.sha256(scrubbed);
            String modelVersion = ollamaPort.getCurrentModelVersion();

            String auditId = aiAuditService.logPreInference(
                    patientId, tenantId, doctorId,
                    ClinicalClassification.SURGICAL_CANDIDACY, promptHash, modelVersion);

            long start = System.currentTimeMillis();
            String rawOutput = ollamaPort.generateRecommendation(
                    scrubbed, ClinicalClassification.SURGICAL_CANDIDACY, CANDIDACY_MAX_TOKENS);
            long durationMs = System.currentTimeMillis() - start;

            IaRecommendation saved = IaRecommendation.create(
                    patientId, tenantId, doctorId, modelVersion,
                    promptHash, rawOutput, ClinicalClassification.SURGICAL_CANDIDACY, 0.70);
            IaRecommendation persisted = recommendationRepository.save(saved);

            aiAuditService.logPostInference(auditId, persisted.recommendationId().value(),
                    ClinicalClassification.SURGICAL_CANDIDACY, 0.70, durationMs, true);

            return rawOutput;

        } catch (OllamaPort.OllamaUnavailableException e) {
            aiAuditService.logAiFallback(ClinicalClassification.SURGICAL_CANDIDACY,
                    e.getMessage(), tenantId);
            return null;
        }
    }

    /**
     * Predicts dropout risk combining the deterministic scoring model with AI retention strategies.
     *
     * @param metrics          patient engagement metrics for deterministic scoring
     * @param metricsContext   structured context string for AI retention strategy generation
     * @param patientId        the patient being assessed
     * @param tenantId         clinical center context
     * @param doctorId         requesting physician
     * @param patientUuid      patient UUID for anonymization
     * @return dropout risk prediction result
     */
    @Timed(value = "bariatric.ai.dropout.risk",
           description = "Time to predict dropout risk")
    public DropoutRiskPrediction predictDropoutRisk(
            DropoutRiskScoringService.PatientDropoutMetrics metrics,
            String metricsContext,
            PatientId patientId,
            TenantId tenantId,
            UUID doctorId,
            UUID patientUuid) {

        // Step 1: Always run deterministic scoring (no AI dependency)
        DropoutRiskScoringService.DropoutRiskResult deterministicResult =
                dropoutRiskScoringService.computeScore(metrics);

        // Step 2: Augment with AI retention strategies if risk is MODERATE or higher
        IaRecommendation aiRecommendation = null;
        if (deterministicResult.riskLevel() != DropoutRiskScoringService.RiskLevel.LOW
                && ollamaPort.isAvailable()) {

            try {
                String scrubbed = anonymizer.anonymize(metricsContext, patientUuid, LocalDate.now());
                String promptHash = AiAuditService.sha256(scrubbed);
                String modelVersion = ollamaPort.getCurrentModelVersion();

                String auditId = aiAuditService.logPreInference(patientId, tenantId, doctorId,
                        ClinicalClassification.DROPOUT_RISK, promptHash, modelVersion);

                long start = System.currentTimeMillis();
                String rawOutput = ollamaPort.generateRecommendation(
                        scrubbed, ClinicalClassification.DROPOUT_RISK, DROPOUT_RISK_MAX_TOKENS);
                long durationMs = System.currentTimeMillis() - start;

                IaRecommendation rec = IaRecommendation.create(
                        patientId, tenantId, doctorId, modelVersion, promptHash,
                        rawOutput, ClinicalClassification.DROPOUT_RISK, 0.70);
                aiRecommendation = recommendationRepository.save(rec);

                aiAuditService.logPostInference(auditId, aiRecommendation.recommendationId().value(),
                        ClinicalClassification.DROPOUT_RISK, 0.70, durationMs, true);

            } catch (OllamaPort.OllamaUnavailableException e) {
                log.warn("[AI] Dropout risk AI augmentation unavailable — {}", e.getMessage());
                aiAuditService.logAiFallback(ClinicalClassification.DROPOUT_RISK,
                        e.getMessage(), tenantId);
            }
        }

        meterRegistry.counter("bariatric.ai.dropout.predictions",
                "risk_level", deterministicResult.riskLevel().name()).increment();

        return new DropoutRiskPrediction(deterministicResult, aiRecommendation);
    }

    // =========================================================================
    // Clinical Summary Generation
    // =========================================================================

    /**
     * Generates an AI-assisted executive clinical summary for a patient.
     *
     * <p>The input context MUST have {@code anonymizationVerified = true}.
     * On fallback, returns a {@link ClinicalSummaryResult} with empty lists,
     * {@code confidence_score = 0.0}, and {@code fallbackApplied = true}.
     *
     * @param context   anonymized patient context from PatientContextAnonymizer
     * @param patientId domain PatientId for audit persistence
     * @param tenantId  clinical center tenant context
     * @param doctorId  UUID of the requesting physician
     * @return ClinicalSummaryResult with AI analysis or deterministic fallback
     */
    @Timed(value = "bariatric.ai.clinical.summary",
           description = "Time to generate clinical summary with AI")
    public ClinicalSummaryResult generateClinicalSummary(AnonymizedPatientContext context,
                                                          PatientId patientId,
                                                          TenantId tenantId,
                                                          UUID doctorId) {

        if (!context.anonymizationVerified()) {
            log.error("[SECURITY] Clinical summary rejected — anonymizationVerified is false. " +
                    "patientToken={}", context.patientToken());
            return ClinicalSummaryResult.fallback(context.patientToken(),
                    "anonymization_verification_failed");
        }

        if (!ollamaPort.isAvailable()) {
            aiAuditService.recordFallback(context.patientToken(),
                    ClinicalClassification.CLINICAL_SUMMARY, "Ollama unavailable");
            return ClinicalSummaryResult.fallback(context.patientToken(), "ollama_unavailable");
        }

        String userMessageJson = serializeContextToJson(context);
        if (userMessageJson == null) {
            return ClinicalSummaryResult.fallback(context.patientToken(), "context_serialization_failed");
        }

        String fullPrompt = buildClinicalSummarySystemPrompt() + JSON_OUTPUT_INSTRUCTION
                + "\n\n---\nDATO CLÍNICO DEL PACIENTE (anonimizado):\n" + userMessageJson;

        String promptHash = AiAuditService.sha256(fullPrompt);
        String modelVersion = ollamaPort.getCurrentModelVersion();

        String auditId = aiAuditService.recordPreInference(
                context.patientToken(), tenantId, doctorId,
                ClinicalClassification.CLINICAL_SUMMARY, promptHash, modelVersion);

        long start = System.currentTimeMillis();
        try {
            String rawOutput = ollamaPort.generateRecommendation(
                    fullPrompt, ClinicalClassification.CLINICAL_SUMMARY, SUMMARY_MAX_TOKENS);

            long durationMs = System.currentTimeMillis() - start;

            ClinicalSummaryResult result = parseClinicalSummaryResponse(rawOutput, context.patientToken());

            if (result.confidenceScore() < CONFIDENCE_HUMAN_REVIEW_THRESHOLD) {
                result = result.withRequiresHumanReview(true);
            }

            aiAuditService.recordPostInference(
                    auditId, patientId, rawOutput, result.confidenceScore(), durationMs);

            meterRegistry.counter("bariatric.ai.summary.completed",
                    "model", modelVersion).increment();

            log.info("[AI] Clinical summary generated — token={} phase={} confidence={} durationMs={}",
                    context.patientToken(), result.faseActual(),
                    result.confidenceScore(), durationMs);

            return result;

        } catch (OllamaPort.OllamaUnavailableException e) {
            log.warn("[AI] Clinical summary fallback — token={} reason={}",
                    context.patientToken(), e.getMessage());
            aiAuditService.recordFallback(context.patientToken(),
                    ClinicalClassification.CLINICAL_SUMMARY, e.getMessage());
            meterRegistry.counter("bariatric.ai.summary.fallback").increment();
            return ClinicalSummaryResult.fallback(context.patientToken(), e.getMessage());
        }
    }

    // =========================================================================
    // System Prompt Builders
    // =========================================================================

    /**
     * Builds the system prompt for surgical candidacy evaluation.
     * In production, this would be loaded from /ai/prompts/fase1/01_candidatura_evaluacion.md.
     * For this implementation the core instructions are inlined.
     */
    private String buildCandidacySystemPrompt() {
        return """
                [ROL]
                Eres un asistente de análisis clínico especializado en cirugía bariátrica y metabólica.
                Tu función es apoyar al equipo médico con análisis estructurado de datos clínicos anonimizados.
                NO eres un médico y NO tomas decisiones clínicas autónomas.
                Todas tus recomendaciones requieren revisión obligatoria por parte del médico tratante.

                [CRITERIOS IFSO 2022]
                - IMC >= 40.0: APTO sin comorbilidades requeridas
                - IMC 35.0-39.9: APTO solo con comorbilidad calificante mayor
                - IMC 30.0-34.9: APTO solo con DIABETES_MELLITUS_TYPE2 activa (cirugía metabólica)
                - IMC < 30.0: NO_APTO inmediato

                [ESTUDIOS OBLIGATORIOS PARA APTO]
                LABORATORIO_BASICO, ECG, EVALUACION_PSICOLOGICA, EVALUACION_NUTRICIONAL, EVALUACION_ANESTESICA
                Si alguno falta → PENDIENTE_EVALUACION

                [RESTRICCIONES ANTI-ALUCINACIÓN]
                1. Usa SOLO los datos del JSON de entrada. No inventes valores.
                2. Si un campo es nulo o falta, repórtalo como ausente.
                3. Ante incertidumbre: PENDIENTE_EVALUACION con confidence_score < 0.6

                [FORMATO DE SALIDA OBLIGATORIO]
                Responde ÚNICAMENTE con JSON válido con esta estructura exacta:
                {
                  "estado_candidatura": "APTO|NO_APTO|PENDIENTE_EVALUACION",
                  "confidence_score": 0.0,
                  "requires_human_review": true,
                  "criterio_principal": "...",
                  "comorbilidades_calificantes": [],
                  "estudios_faltantes_obligatorios": [],
                  "estudios_faltantes_recomendados": [],
                  "recomendaciones_clinicas": [],
                  "factores_riesgo_quirurgico": [],
                  "resumen_justificacion": "..."
                }
                requires_human_review SIEMPRE true. Sin excepciones.""";
    }

    /**
     * Builds the system prompt for AI-assisted clinical summary generation.
     * In production, loaded from /ai/prompts/fase7/03_resumen_clinico.md.
     */
    private String buildClinicalSummarySystemPrompt() {
        return """
                [ROL]
                Eres un asistente de análisis clínico especializado en cirugía bariátrica y metabólica.
                Tu función es generar resúmenes ejecutivos claros y precisos sobre el estado clínico
                actual de pacientes, basándote exclusivamente en datos clínicos anonimizados.
                NO eres un médico y NO tomas decisiones clínicas autónomas.
                Tus resúmenes son apoyo para el equipo médico y requieren revisión obligatoria.

                [INSTRUCCIONES DE RESUMEN]
                1. Sintetiza el estado clínico actual en un párrafo ejecutivo claro y conciso.
                2. Identifica logros clínicamente relevantes (pérdida de peso, mejora de comorbilidades).
                3. Detecta alertas activas que requieran atención del equipo médico.
                4. Propone recomendaciones inmediatas priorizadas por urgencia.
                5. Sugiere próximos pasos para el equipo clínico y el paciente.
                6. Determina la fase clínica actual del paciente.

                [RESTRICCIONES ANTI-ALUCINACIÓN]
                1. Usa SOLO los datos del JSON de entrada. No inventes valores ni situaciones.
                2. Si un campo es nulo o falta, indícalo como "no disponible" — no asumas valores.
                3. Mantén un tono clínico profesional. Evita dramatizar o minimizar sin base en datos.
                4. Si los datos son insuficientes para un resumen confiable: confidence_score < 0.5.

                [FASES CLÍNICAS VÁLIDAS]
                PRE_EVALUACION | PRE_OPERATORIO | POST_OP_TEMPRANO | POST_OP_MES_3 |
                POST_OP_MES_6 | POST_OP_MES_12 | SEGUIMIENTO_LARGO_PLAZO | NO_DETERMINADO

                [FORMATO DE SALIDA OBLIGATORIO]
                Responde ÚNICAMENTE con JSON válido con esta estructura exacta:
                {
                  "resumen_ejecutivo": "...",
                  "fase_actual": "FASE_CLINICA",
                  "logros_principales": ["...", "..."],
                  "alertas_activas": ["...", "..."],
                  "recomendaciones_inmediatas": ["...", "..."],
                  "proximos_pasos": ["...", "..."],
                  "confidence_score": 0.0,
                  "requires_human_review": true
                }
                requires_human_review SIEMPRE true. Sin excepciones.
                logros_principales, alertas_activas, recomendaciones_inmediatas y proximos_pasos
                son arrays de strings — máximo 5 elementos cada uno.""";
    }

    /**
     * Builds the system prompt for postoperative risk detection.
     * In production, loaded from /ai/prompts/fase2/02_deteccion_riesgos.md.
     */
    private String buildPostOpRiskSystemPrompt() {
        return """
                [ROL]
                Eres un asistente de análisis clínico postoperatorio especializado en seguimiento bariátrico.
                Tu función es identificar señales de riesgo en datos de evolución postoperatoria anonimizados.
                NO eres un médico. Toda alerta requiere validación por el médico tratante.

                [UMBRALES CRÍTICOS]
                - Hemoglobina < 8.0 g/dL → CRITICO (debe ser nivel_alerta = CRITICO)
                - Albúmina < 2.5 g/dL → CRITICO
                - PEPP < 25% en MES_3 → ALTO (RULE_POSTOP_004)
                - Vitamina B12 < 200 pg/mL (BYPASS/MINI_BYPASS/REVISION) → ALTO
                - Vitamina D < 20 ng/mL → ALTO
                - Ferritina < 12 ng/mL → ALTO
                - Fiebre en primeros 30 días postcirugía → CRITICO
                - Dolor abdominal + fiebre simultáneos → CRITICO

                [RESTRICCIONES ANTI-ALUCINACIÓN]
                1. Genera alertas SOLO para síntomas presentes en el JSON de entrada.
                2. No asumas que un valor nulo es normal. Trátalo como no disponible.
                3. Aplica alertas específicas según el tipo_cirugia del input.

                [FORMATO DE SALIDA OBLIGATORIO]
                Responde ÚNICAMENTE con JSON válido con esta estructura exacta:
                {
                  "nivel_alerta": "BAJO|MEDIO|ALTO|CRITICO",
                  "alertas_detectadas": [
                    {
                      "tipo": "TIPO_EN_MAYUSCULAS",
                      "descripcion": "...",
                      "severidad": "BAJO|MEDIO|ALTO|CRITICO",
                      "accion_requerida": "...",
                      "plazo": "INMEDIATO|24H|48H|PROXIMA_CITA"
                    }
                  ],
                  "tendencia_peso": "ADECUADA|LENTA|ESTANCADA|REBOTE",
                  "cumplimiento_hito": true,
                  "recomendaciones_inmediatas": [],
                  "confidence_score": 0.0
                }""";
    }

    // =========================================================================
    // JSON Response Parsers
    // =========================================================================

    /**
     * Parses the raw Ollama text output into a {@link ClinicalSummaryResult}.
     * Falls back to a safe empty result with confidence 0.0 on any error.
     *
     * @param rawOutput    the raw text from Ollama (should be a JSON string)
     * @param patientToken the patient token for error logging context
     * @return parsed result or fallback on any parse error
     */
    private ClinicalSummaryResult parseClinicalSummaryResponse(String rawOutput, String patientToken) {
        if (rawOutput == null || rawOutput.isBlank()) {
            log.warn("[AI] Empty clinical summary response — token={}", patientToken);
            return ClinicalSummaryResult.fallback(patientToken, "empty_ollama_response");
        }

        try {
            String json = extractJson(rawOutput);
            JsonNode root = objectMapper.readTree(json);

            String resumen = getTextOrDefault(root, "resumen_ejecutivo",
                    "Resumen no disponible. Revisión manual requerida.");
            String fase = getTextOrDefault(root, "fase_actual", "NO_DETERMINADO");
            double confidence = getDoubleOrDefault(root, "confidence_score", 0.5);

            List<String> logros = parseStringArray(root, "logros_principales");
            List<String> alertas = parseStringArray(root, "alertas_activas");
            List<String> recomendaciones = parseStringArray(root, "recomendaciones_inmediatas");
            List<String> proximosPasos = parseStringArray(root, "proximos_pasos");

            return new ClinicalSummaryResult(
                    resumen, fase, logros, alertas, recomendaciones,
                    proximosPasos, confidence, true, false, null);

        } catch (Exception e) {
            log.warn("[AI] Failed to parse clinical summary response — token={} error={}",
                    patientToken, e.getMessage());
            meterRegistry.counter("bariatric.ai.parse.errors",
                    "classification", "CLINICAL_SUMMARY").increment();
            return ClinicalSummaryResult.fallback(patientToken, "json_parse_error: " + e.getMessage());
        }
    }

    /**
     * Parses the raw Ollama text output into a {@link CandidacyAiResult}.
     * If parsing fails (invalid JSON, missing fields), returns a safe fallback result
     * with PENDIENTE_EVALUACION and confidence 0.0.
     *
     * @param rawOutput    the raw text from Ollama (should be a JSON string)
     * @param patientToken the patient token for error logging context
     * @return parsed result or fallback on any parse error
     */
    private CandidacyAiResult parseCandidacyResponse(String rawOutput, String patientToken) {
        if (rawOutput == null || rawOutput.isBlank()) {
            log.warn("[AI] Empty candidacy response — token={}", patientToken);
            return CandidacyAiResult.fallback(patientToken, "empty_ollama_response");
        }

        try {
            // Strip potential markdown code fences
            String json = extractJson(rawOutput);
            JsonNode root = objectMapper.readTree(json);

            String estado = getTextOrDefault(root, "estado_candidatura", "PENDIENTE_EVALUACION");
            double confidence = getDoubleOrDefault(root, "confidence_score", 0.5);
            String criterio = getTextOrDefault(root, "criterio_principal", "No determinado");
            String resumen = getTextOrDefault(root, "resumen_justificacion", "Análisis no disponible");

            List<String> comorbilidadesCalificantes = parseStringArray(root, "comorbilidades_calificantes");
            List<String> estudiosFaltantesObligatorios = parseStringArray(root, "estudios_faltantes_obligatorios");
            List<String> recomendaciones = parseStringArray(root, "recomendaciones_clinicas");

            return new CandidacyAiResult(
                    estado, confidence, true, criterio,
                    comorbilidadesCalificantes, estudiosFaltantesObligatorios,
                    recomendaciones, resumen, false, null);

        } catch (Exception e) {
            log.warn("[AI] Failed to parse candidacy response — token={} error={}",
                    patientToken, e.getMessage());
            meterRegistry.counter("bariatric.ai.parse.errors",
                    "classification", "SURGICAL_CANDIDACY").increment();
            return CandidacyAiResult.fallback(patientToken, "json_parse_error: " + e.getMessage());
        }
    }

    /**
     * Parses the raw Ollama text output into a {@link PostOpRiskResult}.
     * Falls back to a safe BAJO-level result with requires_human_review = true on any error.
     *
     * @param rawOutput    the raw text from Ollama
     * @param patientToken the patient token for error logging context
     * @return parsed result or fallback on any parse error
     */
    private PostOpRiskResult parsePostOpRiskResponse(String rawOutput, String patientToken) {
        if (rawOutput == null || rawOutput.isBlank()) {
            log.warn("[AI] Empty postop response — token={}", patientToken);
            return PostOpRiskResult.fallback(patientToken, "empty_ollama_response");
        }

        try {
            String json = extractJson(rawOutput);
            JsonNode root = objectMapper.readTree(json);

            String nivelAlerta = getTextOrDefault(root, "nivel_alerta", "BAJO");
            String tendenciaPeso = getTextOrDefault(root, "tendencia_peso", "ADECUADA");
            boolean cumplimientoHito = root.path("cumplimiento_hito").asBoolean(true);
            double confidence = getDoubleOrDefault(root, "confidence_score", 0.5);
            List<String> recomendaciones = parseStringArray(root, "recomendaciones_inmediatas");

            List<AlertaDetectada> alertas = new ArrayList<>();
            JsonNode alertasNode = root.path("alertas_detectadas");
            if (alertasNode.isArray()) {
                for (JsonNode alertaNode : alertasNode) {
                    alertas.add(new AlertaDetectada(
                            getTextOrDefault(alertaNode, "tipo", "DESCONOCIDO"),
                            getTextOrDefault(alertaNode, "descripcion", ""),
                            getTextOrDefault(alertaNode, "severidad", "BAJO"),
                            getTextOrDefault(alertaNode, "accion_requerida", ""),
                            getTextOrDefault(alertaNode, "plazo", "PROXIMA_CITA")
                    ));
                }
            }

            return new PostOpRiskResult(
                    nivelAlerta, alertas, tendenciaPeso, cumplimientoHito,
                    recomendaciones, confidence, true, false, null);

        } catch (Exception e) {
            log.warn("[AI] Failed to parse postop response — token={} error={}",
                    patientToken, e.getMessage());
            meterRegistry.counter("bariatric.ai.parse.errors",
                    "classification", "POSTOP_RISK_DETECTION").increment();
            return PostOpRiskResult.fallback(patientToken, "json_parse_error: " + e.getMessage());
        }
    }

    // =========================================================================
    // Parsing Utilities
    // =========================================================================

    /**
     * Strips markdown code fences and extracts the raw JSON content from an Ollama response.
     * Handles cases where the model wraps the JSON in ```json ... ``` blocks despite instructions.
     */
    private String extractJson(String rawOutput) {
        String trimmed = rawOutput.trim();
        if (trimmed.startsWith("```")) {
            int firstNewline = trimmed.indexOf('\n');
            int lastFence = trimmed.lastIndexOf("```");
            if (firstNewline > 0 && lastFence > firstNewline) {
                return trimmed.substring(firstNewline + 1, lastFence).trim();
            }
        }
        return trimmed;
    }

    private String getTextOrDefault(JsonNode node, String field, String defaultValue) {
        JsonNode fieldNode = node.path(field);
        return fieldNode.isMissingNode() || fieldNode.isNull() ? defaultValue : fieldNode.asText(defaultValue);
    }

    private double getDoubleOrDefault(JsonNode node, String field, double defaultValue) {
        JsonNode fieldNode = node.path(field);
        return fieldNode.isMissingNode() || fieldNode.isNull() ? defaultValue : fieldNode.asDouble(defaultValue);
    }

    private List<String> parseStringArray(JsonNode root, String field) {
        List<String> result = new ArrayList<>();
        JsonNode arrayNode = root.path(field);
        if (arrayNode.isArray()) {
            arrayNode.forEach(item -> {
                if (item.isTextual()) result.add(item.asText());
            });
        }
        return result;
    }

    private String serializeContextToJson(Object context) {
        try {
            return objectMapper.writeValueAsString(context);
        } catch (Exception e) {
            log.error("[AI] Failed to serialize context to JSON — {}", e.getMessage());
            return null;
        }
    }

    // =========================================================================
    // Result Types
    // =========================================================================

    /**
     * Result of an AI-assisted surgical candidacy evaluation.
     * Always includes requires_human_review = true (hardcoded for SURGICAL_CANDIDACY).
     */
    public record CandidacyAiResult(
            String estadoCandidatura,
            double confidenceScore,
            boolean requiresHumanReview,
            String criterioPrincipal,
            List<String> comorbilidadesCalificantes,
            List<String> estudiosFaltantesObligatorios,
            List<String> recomendacionesClincias,
            String resumenJustificacion,
            boolean fallbackApplied,
            String fallbackReason
    ) {
        /** Creates a safe fallback result for when AI is unavailable or fails. */
        public static CandidacyAiResult fallback(String patientToken, String reason) {
            return new CandidacyAiResult(
                    "PENDIENTE_EVALUACION", 0.0, true,
                    "Análisis de IA no disponible — evaluación determinística aplicada",
                    List.of(), List.of(),
                    List.of("Evaluación de IA no disponible. Revisar manualmente."),
                    "El sistema de análisis de IA no estuvo disponible para este paciente (" + patientToken +
                    "). La evaluación fue realizada exclusivamente por reglas determinísticas. " +
                    "Requiere revisión médica obligatoria.",
                    true, reason
            );
        }

        /** Returns a copy with requires_human_review set to the given value. */
        public CandidacyAiResult withRequiresHumanReview(boolean value) {
            return new CandidacyAiResult(estadoCandidatura, confidenceScore, value, criterioPrincipal,
                    comorbilidadesCalificantes, estudiosFaltantesObligatorios,
                    recomendacionesClincias, resumenJustificacion, fallbackApplied, fallbackReason);
        }
    }

    /**
     * Result of an AI-assisted postoperative risk detection analysis.
     */
    public record PostOpRiskResult(
            String nivelAlerta,
            List<AlertaDetectada> alertasDetectadas,
            String tendenciaPeso,
            boolean cumplimientoHito,
            List<String> recomendacionesInmediatas,
            double confidenceScore,
            boolean requiresHumanReview,
            boolean fallbackApplied,
            String fallbackReason
    ) {
        /** Creates a safe fallback result for when AI is unavailable or fails. */
        public static PostOpRiskResult fallback(String patientToken, String reason) {
            return new PostOpRiskResult(
                    "BAJO", List.of(), "ADECUADA", false,
                    List.of("Análisis de IA no disponible. Requiere revisión médica manual."),
                    0.0, true, true, reason
            );
        }

        /** Returns a copy with requires_human_review set to the given value. */
        public PostOpRiskResult withRequiresHumanReview(boolean value) {
            return new PostOpRiskResult(nivelAlerta, alertasDetectadas, tendenciaPeso, cumplimientoHito,
                    recomendacionesInmediatas, confidenceScore, value, fallbackApplied, fallbackReason);
        }
    }

    /**
     * Individual clinical alert detected in a postoperative follow-up analysis.
     */
    public record AlertaDetectada(
            String tipo,
            String descripcion,
            String severidad,
            String accionRequerida,
            String plazo
    ) {}

    /**
     * Result of an AI-assisted clinical summary generation.
     * Always includes requires_human_review = true.
     */
    public record ClinicalSummaryResult(
            String resumenEjecutivo,
            String faseActual,
            List<String> logrosPrincipales,
            List<String> alertasActivas,
            List<String> recomendacionesInmediatas,
            List<String> proximosPasos,
            double confidenceScore,
            boolean requiresHumanReview,
            boolean fallbackApplied,
            String fallbackReason
    ) {
        /** Creates a safe fallback result for when AI is unavailable or fails. */
        public static ClinicalSummaryResult fallback(String patientToken, String reason) {
            return new ClinicalSummaryResult(
                    "El motor de análisis de IA no estuvo disponible para este paciente (" +
                    patientToken + "). Revise el historial clínico manualmente.",
                    "NO_DETERMINADO",
                    List.of(),
                    List.of("Análisis de IA no disponible. Revisión médica manual requerida."),
                    List.of("Revisar historial clínico.", "Verificar adherencia.", "Confirmar próxima cita."),
                    List.of("Agendar control según protocolo."),
                    0.0, true, true, reason
            );
        }

        /** Returns a copy with requires_human_review set to the given value. */
        public ClinicalSummaryResult withRequiresHumanReview(boolean value) {
            return new ClinicalSummaryResult(resumenEjecutivo, faseActual, logrosPrincipales,
                    alertasActivas, recomendacionesInmediatas, proximosPasos,
                    confidenceScore, value, fallbackApplied, fallbackReason);
        }
    }

    /**
     * Combined dropout risk prediction result with both deterministic score and optional AI context.
     */
    public record DropoutRiskPrediction(
            DropoutRiskScoringService.DropoutRiskResult deterministicResult,
            IaRecommendation aiRecommendation
    ) {
        /** True if AI augmentation was successfully obtained. */
        public boolean hasAiAugmentation() {
            return aiRecommendation != null;
        }
    }
}
