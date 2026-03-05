package com.bariatric.platform.infrastructure.ai;

import com.bariatric.platform.domain.model.patient.Comorbidity;
import com.bariatric.platform.domain.model.patient.Patient;
import com.bariatric.platform.domain.model.shared.ClinicalStatus;
import com.bariatric.platform.domain.service.CandidacyEvaluationResult;
import com.bariatric.platform.domain.service.CandidacyEvaluationService;
import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.MeterRegistry;
import io.micrometer.core.instrument.Timer;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.CompletableFuture;

/**
 * Motor de decisión híbrido para evaluación de candidatura bariátrica.
 *
 * Principio invariante: las reglas determinísticas Java tienen autoridad final absoluta.
 * La IA enriquece el contexto pero NUNCA puede revertir una decisión determinística.
 *
 * Flujo:
 *   1. Verificar contraindicaciones absolutas (hard-stop, sin IA)
 *   2. Aplicar reglas IFSO 2022 de candidatura
 *   3. Si pasa reglas base y useAI=true → anonimizar → enviar a Ollama
 *   4. Combinar: IA agrega estudios faltantes y contexto, no cambia decisión base
 *   5. Retornar HybridDecisionResult con todos los campos de auditoría
 */
@Service
public class HybridDecisionEngine {

    private static final Logger log = LoggerFactory.getLogger(HybridDecisionEngine.class);

    // Umbrales de candidatura (IFSO 2022)
    private static final double BMI_THRESHOLD_NO_COMORBIDITY    = 40.0;
    private static final double BMI_THRESHOLD_WITH_COMORBIDITY  = 35.0;
    private static final double BMI_THRESHOLD_DM2_ONLY          = 30.0;
    private static final int    MIN_AGE                          = 18;
    private static final int    MAX_AGE_FLAG                     = 65;

    // Métricas Micrometer
    private final Counter hardStopCounter;
    private final Counter aiEscalationCounter;
    private final Counter aiUnavailableCounter;
    private final Timer   hybridLatencyTimer;

    private final PatientContextAnonymizer     anonymizer;
    private final OllamaAdapter                ollamaAdapter;
    private final CandidacyEvaluationService   candidacyEvaluationService;
    private final AiAuditService               auditService;

    @Autowired
    public HybridDecisionEngine(
            PatientContextAnonymizer anonymizer,
            OllamaAdapter ollamaAdapter,
            CandidacyEvaluationService candidacyEvaluationService,
            AiAuditService auditService,
            MeterRegistry meterRegistry) {

        this.anonymizer                  = anonymizer;
        this.ollamaAdapter               = ollamaAdapter;
        this.candidacyEvaluationService  = candidacyEvaluationService;
        this.auditService                = auditService;

        // Registrar métricas
        this.hardStopCounter = Counter.builder("bariatric.hybrid.hard_stop.total")
                .description("Total de evaluaciones terminadas por contraindicación absoluta")
                .register(meterRegistry);

        this.aiEscalationCounter = Counter.builder("bariatric.hybrid.ai_escalation.total")
                .description("Total de evaluaciones enviadas a Ollama para enriquecimiento")
                .register(meterRegistry);

        this.aiUnavailableCounter = Counter.builder("bariatric.hybrid.ai_unavailable.total")
                .description("Total de evaluaciones donde Ollama no estaba disponible")
                .register(meterRegistry);

        this.hybridLatencyTimer = Timer.builder("bariatric.hybrid.evaluation.duration")
                .description("Duración total de la evaluación híbrida en milisegundos")
                .register(meterRegistry);
    }

    /**
     * Evalúa la candidatura de un paciente aplicando el motor híbrido completo.
     *
     * @param patient  Paciente a evaluar (datos completos del dominio)
     * @param useAI    Si true y el paciente pasa las reglas base, se invoca Ollama
     * @return         HybridDecisionResult con status, reasoning y metadatos de auditoría
     */
    public HybridDecisionResult evaluate(Patient patient, boolean useAI) {
        String sessionToken = UUID.randomUUID().toString();
        Instant start = Instant.now();

        log.info("[HDE] Iniciando evaluación híbrida. session={} useAI={}", sessionToken, useAI);

        return hybridLatencyTimer.record(() -> {
            try {
                // PASO 1: Contraindicaciones absolutas — hard-stop sin IA
                HardStopResult hardStop = checkAbsoluteContraindications(patient);
                if (hardStop.hasContraindication()) {
                    hardStopCounter.increment();
                    log.info("[HDE] Hard-stop activado. session={} rule={}", sessionToken, hardStop.triggeredRule());
                    auditService.recordHardStop(sessionToken, hardStop.triggeredRule(), patient.id());
                    return buildNoAptoResult(hardStop, sessionToken, start);
                }

                // PASO 2: Reglas IFSO 2022 de candidatura
                CandidacyEvaluationResult candidacyResult = candidacyEvaluationService.evaluateWithResult(patient);
                log.debug("[HDE] Resultado reglas IFSO. session={} status={}", sessionToken, candidacyResult.status());

                if (candidacyResult.status() == ClinicalStatus.NO_APTO) {
                    return buildDeterministicNoAptoResult(candidacyResult, sessionToken, start);
                }

                // PASO 3: Enriquecimiento con IA (si está habilitado y el paciente es candidato)
                if (useAI) {
                    return evaluateWithAi(patient, candidacyResult, sessionToken, start);
                }

                // Sin IA: retornar resultado determinístico puro
                return buildDeterministicResult(candidacyResult, sessionToken, start);

            } catch (Exception e) {
                log.error("[HDE] Error inesperado en evaluación híbrida. session={}", sessionToken, e);
                return buildErrorFallbackResult(sessionToken, start, e.getMessage());
            }
        });
    }

    // -------------------------------------------------------------------------
    // PASO 1: Contraindicaciones absolutas
    // -------------------------------------------------------------------------

    /**
     * Verifica las contraindicaciones absolutas definidas en el protocolo IFSO 2022.
     * Si alguna se cumple, la evaluación termina inmediatamente sin invocar a la IA.
     * Estas reglas tienen autoridad final absoluta y NUNCA son modificadas por la IA.
     *
     * Reglas implementadas:
     * <ul>
     *   <li>RULE_CONTRAIND_001: Neoplasia maligna activa</li>
     *   <li>RULE_CONTRAIND_002: Trastorno psiquiátrico severo no controlado</li>
     *   <li>RULE_CONTRAIND_003: Abuso activo de sustancias</li>
     *   <li>RULE_CONTRAIND_004: Cirrosis hepática descompensada (Child-Pugh C)</li>
     *   <li>RULE_CONTRAIND_005: Enfermedad cardiopulmonar severa no controlada</li>
     * </ul>
     */
    private HardStopResult checkAbsoluteContraindications(Patient patient) {
        // RULE_CONTRAIND_001: Active malignancy — absolute contraindication
        if (patient.comorbidities().contains(Comorbidity.ACTIVE_MALIGNANCY)) {
            return HardStopResult.triggered(
                "RULE_CONTRAIND_001",
                "Contraindicación absoluta: neoplasia maligna activa. " +
                "La cirugía bariátrica está contraindicada hasta completar tratamiento oncológico " +
                "y un período libre de enfermedad mínimo de 5 años para la mayoría de neoplasias. " +
                "Derivar a oncología para evaluación de estado actual."
            );
        }

        // RULE_CONTRAIND_002: Severe uncontrolled psychiatric disorder
        if (patient.comorbidities().contains(Comorbidity.SEVERE_PSYCHIATRIC_DISORDER)) {
            return HardStopResult.triggered(
                "RULE_CONTRAIND_002",
                "Contraindicación absoluta: trastorno psiquiátrico severo no controlado. " +
                "Criterio IFSO 2022: se requiere estabilización psiquiátrica completa y clearance " +
                "del especialista antes de reconsiderar candidatura quirúrgica bariátrica."
            );
        }

        // RULE_CONTRAIND_003: Active substance abuse
        if (patient.comorbidities().contains(Comorbidity.ACTIVE_SUBSTANCE_ABUSE)) {
            return HardStopResult.triggered(
                "RULE_CONTRAIND_003",
                "Contraindicación absoluta: abuso activo de sustancias. " +
                "Criterio IFSO 2022: se requiere abstinencia mínima documentada de 12 meses " +
                "y tratamiento de desintoxicación completado antes de reconsiderar candidatura."
            );
        }

        // RULE_CONTRAIND_004: Decompensated liver cirrhosis (Child-Pugh C)
        if (patient.comorbidities().contains(Comorbidity.LIVER_CIRRHOSIS_DECOMPENSATED)) {
            return HardStopResult.triggered(
                "RULE_CONTRAIND_004",
                "Contraindicación absoluta: cirrosis hepática descompensada (Child-Pugh C). " +
                "El riesgo perioperatorio es inaceptablemente alto. " +
                "Derivar a hepatología para evaluación y eventualmente trasplante hepático."
            );
        }

        // RULE_CONTRAIND_005: Severe uncontrolled cardiopulmonary disease
        if (patient.comorbidities().contains(Comorbidity.SEVERE_CARDIOPULMONARY_DISEASE)) {
            return HardStopResult.triggered(
                "RULE_CONTRAIND_005",
                "Contraindicación absoluta: enfermedad cardiopulmonar severa no controlada. " +
                "El riesgo anestésico y perioperatorio supera el beneficio potencial de la cirugía bariátrica. " +
                "Requiere optimización cardiológica y/o pulmonar completa antes de reconsiderar candidatura."
            );
        }

        return HardStopResult.none();
    }

    // -------------------------------------------------------------------------
    // PASO 3-4: Enriquecimiento con IA
    // -------------------------------------------------------------------------

    private HybridDecisionResult evaluateWithAi(
            Patient patient,
            CandidacyEvaluationResult candidacyResult,
            String sessionToken,
            Instant start) {

        try {
            // Anonimizar SIEMPRE antes de cualquier llamada a Ollama
            PatientContextAnonymizer.AnonymizedPatientContext anonContext = anonymizer.anonymize(patient, sessionToken);
            log.debug("[HDE] Anonimización completada. session={} fieldsIncluded={}",
                    sessionToken, anonContext.getIncludedFieldNames());

            // Auditoría pre-inferencia
            auditService.recordPreInference(sessionToken, anonContext.getIncludedFieldNames());

            aiEscalationCounter.increment();

            // Llamada asíncrona a Ollama con timeout gestionado por OllamaAdapter
            CompletableFuture<OllamaAiResponse> aiFuture =
                    ollamaAdapter.evaluateCandidacyAsync(anonContext, sessionToken);

            OllamaAiResponse aiResponse = aiFuture.get(); // OllamaAdapter gestiona el timeout

            // Auditoría post-inferencia
            auditService.recordPostInference(sessionToken, aiResponse.getProcessingTimeMs(),
                    aiResponse.getConfidenceScore(), aiResponse.requiresHumanReview());

            // PASO 4: Combinar reglas determinísticas + IA
            // La IA NUNCA puede cambiar APTO a NO_APTO ni viceversa.
            // Solo puede agregar estudios faltantes, flags de revisión y contexto.
            return applyAiOverrides(candidacyResult, aiResponse, sessionToken, start);

        } catch (java.util.concurrent.ExecutionException | InterruptedException e) {
            // Ollama no disponible: degradar gracefully
            aiUnavailableCounter.increment();
            log.warn("[HDE] Ollama no disponible, degradando a evaluación determinística. session={} cause={}",
                    sessionToken, e.getMessage());
            auditService.recordAiUnavailable(sessionToken, e.getMessage());

            return buildDeterministicResultWithAiFlag(candidacyResult, sessionToken, start,
                    "Ollama no disponible. Evaluación basada únicamente en reglas determinísticas.");
        }
    }

    /**
     * Combina el resultado determinístico con el enriquecimiento de la IA.
     *
     * Reglas de combinación:
     * - El status (APTO/NO_APTO/PENDIENTE) del resultado determinístico siempre prevalece.
     * - La IA puede agregar estudios_faltantes sugeridos.
     * - La IA puede agregar factores de contexto al reasoning.
     * - Si confidence_score de IA < 0.6, se eleva a revisión humana automáticamente.
     * - Si la IA sugiere NO_APTO pero determinístico dice APTO, se eleva a PENDIENTE con revisión humana.
     */
    private HybridDecisionResult applyAiOverrides(
            CandidacyEvaluationResult candidacyResult,
            OllamaAiResponse aiResponse,
            String sessionToken,
            Instant start) {

        List<String> deterministicOverrides = new ArrayList<>(candidacyResult.appliedRules());
        boolean requiresHumanReview = candidacyResult.requiresHumanReview();
        String finalStatus = candidacyResult.status().name();
        List<String> alertas = new ArrayList<>();

        // Si la IA recomienda NO_APTO pero determinístico dice APTO → elevar a PENDIENTE
        if ("NO_APTO".equals(aiResponse.getStatus()) &&
                candidacyResult.status() == ClinicalStatus.APTO) {

            finalStatus = ClinicalStatus.PENDIENTE_EVALUACION.name();
            requiresHumanReview = true;
            deterministicOverrides.add("RULE_HYBRID_001: IA recomendó NO_APTO sobre base APTO determinística. " +
                    "Elevado a PENDIENTE para revisión humana.");
            alertas.add("Discrepancia IA/Determinístico: requiere revisión del equipo médico.");
            log.info("[HDE] Discrepancia IA/Determinístico detectada. session={} aiStatus={} deterministicStatus={}",
                    sessionToken, aiResponse.getStatus(), candidacyResult.status());
        }

        // Escalado automático por baja confianza de IA
        if (aiResponse.getConfidenceScore() < 0.6) {
            requiresHumanReview = true;
            alertas.add(String.format(
                    "Baja confianza de IA (%.2f < 0.60). Evaluación escalada a revisión humana automáticamente.",
                    aiResponse.getConfidenceScore()));
        }

        // Escalado por indicación explícita de la IA
        if (aiResponse.requiresHumanReview()) {
            requiresHumanReview = true;
            alertas.add("IA indicó revisión humana: " + aiResponse.getReviewReason());
        }

        String combinedReasoning = buildCombinedReasoning(candidacyResult, aiResponse, deterministicOverrides);

        long processingMs = Duration.between(start, Instant.now()).toMillis();

        return HybridDecisionResult.builder()
                .sessionToken(sessionToken)
                .status(finalStatus)
                .confidenceScore(aiResponse.getConfidenceScore())
                .reasoning(combinedReasoning)
                .missingStudies(aiResponse.getMissingStudies())
                .deterministicOverrides(deterministicOverrides)
                .requiresHumanReview(requiresHumanReview)
                .reviewReason(requiresHumanReview ? String.join("; ", alertas) : null)
                .aiEnhanced(true)
                .aiModelVersion(aiResponse.getModelVersion())
                .processingTimeMs(processingMs)
                .alertas(alertas)
                .build();
    }

    private String buildCombinedReasoning(
            CandidacyEvaluationResult deterministic,
            OllamaAiResponse ai,
            List<String> overrides) {

        StringBuilder sb = new StringBuilder();
        sb.append("[EVALUACIÓN DETERMINÍSTICA] ").append(deterministic.reasoning()).append("\n\n");
        sb.append("[CONTEXTO IA] ").append(ai.getReasoning()).append("\n\n");
        if (!overrides.isEmpty()) {
            sb.append("[REGLAS APLICADAS] ").append(String.join(" | ", overrides));
        }
        return sb.toString();
    }

    // -------------------------------------------------------------------------
    // Constructores de resultado
    // -------------------------------------------------------------------------

    private HybridDecisionResult buildNoAptoResult(HardStopResult hardStop, String session, Instant start) {
        return HybridDecisionResult.builder()
                .sessionToken(session)
                .status(ClinicalStatus.NO_APTO.name())
                .confidenceScore(1.0)
                .reasoning(hardStop.reasoning())
                .missingStudies(List.of())
                .deterministicOverrides(List.of(hardStop.triggeredRule()))
                .requiresHumanReview(true)
                .reviewReason("Contraindicación absoluta: " + hardStop.triggeredRule())
                .aiEnhanced(false)
                .aiModelVersion(null)
                .processingTimeMs(Duration.between(start, Instant.now()).toMillis())
                .alertas(List.of("HARD-STOP: " + hardStop.triggeredRule()))
                .build();
    }

    private HybridDecisionResult buildDeterministicNoAptoResult(
            CandidacyEvaluationResult result, String session, Instant start) {

        return HybridDecisionResult.builder()
                .sessionToken(session)
                .status(ClinicalStatus.NO_APTO.name())
                .confidenceScore(1.0)
                .reasoning(result.reasoning())
                .missingStudies(result.missingMandatoryStudies())
                .deterministicOverrides(result.appliedRules())
                .requiresHumanReview(result.requiresHumanReview())
                .reviewReason(result.reviewReason())
                .aiEnhanced(false)
                .aiModelVersion(null)
                .processingTimeMs(Duration.between(start, Instant.now()).toMillis())
                .alertas(new ArrayList<>())
                .build();
    }

    private HybridDecisionResult buildDeterministicResult(
            CandidacyEvaluationResult result, String session, Instant start) {

        return HybridDecisionResult.builder()
                .sessionToken(session)
                .status(result.status().name())
                .confidenceScore(0.85)
                .reasoning(result.reasoning())
                .missingStudies(result.missingMandatoryStudies())
                .deterministicOverrides(result.appliedRules())
                .requiresHumanReview(result.requiresHumanReview())
                .reviewReason(result.reviewReason())
                .aiEnhanced(false)
                .aiModelVersion(null)
                .processingTimeMs(Duration.between(start, Instant.now()).toMillis())
                .alertas(new ArrayList<>())
                .build();
    }

    private HybridDecisionResult buildDeterministicResultWithAiFlag(
            CandidacyEvaluationResult result, String session, Instant start, String aiWarning) {

        return HybridDecisionResult.builder()
                .sessionToken(session)
                .status(result.status().name())
                .confidenceScore(0.75)
                .reasoning("[MODO DEGRADADO - IA no disponible] " + result.reasoning())
                .missingStudies(result.missingMandatoryStudies())
                .deterministicOverrides(result.appliedRules())
                .requiresHumanReview(true)
                .reviewReason(aiWarning)
                .aiEnhanced(false)
                .aiModelVersion(null)
                .processingTimeMs(Duration.between(start, Instant.now()).toMillis())
                .alertas(List.of(aiWarning))
                .build();
    }

    private HybridDecisionResult buildErrorFallbackResult(String session, Instant start, String errorMsg) {
        return HybridDecisionResult.builder()
                .sessionToken(session)
                .status(ClinicalStatus.PENDIENTE_EVALUACION.name())
                .confidenceScore(0.0)
                .reasoning("Error interno en el motor de evaluación. Evaluación manual requerida.")
                .missingStudies(List.of())
                .deterministicOverrides(List.of("RULE_ERROR_001: Error en motor híbrido"))
                .requiresHumanReview(true)
                .reviewReason("Error técnico: " + errorMsg)
                .aiEnhanced(false)
                .aiModelVersion(null)
                .processingTimeMs(Duration.between(start, Instant.now()).toMillis())
                .alertas(List.of("ERROR: evaluación manual obligatoria"))
                .build();
    }

    // =========================================================================
    // Clases internas de resultado
    // =========================================================================

    /**
     * Resultado de verificación de contraindicaciones absolutas.
     */
    public record HardStopResult(
            boolean hasContraindication,
            String triggeredRule,
            String reasoning) {

        public static HardStopResult triggered(String rule, String reasoning) {
            return new HardStopResult(true, rule, reasoning);
        }

        public static HardStopResult none() {
            return new HardStopResult(false, null, null);
        }
    }

    /**
     * Resultado enriquecido por IA sobre base determinística.
     */
    public record AiEnhancedResult(
            String baseStatus,
            String finalStatus,
            double aiConfidenceScore,
            List<String> aiAddedStudies,
            boolean discrepancyDetected,
            String discrepancyReason) {
    }

    /**
     * Resultado final del motor híbrido.
     */
    public static class HybridDecisionResult {

        private final String sessionToken;
        private final String status;
        private final double confidenceScore;
        private final String reasoning;
        private final List<String> missingStudies;
        private final List<String> deterministicOverrides;
        private final boolean requiresHumanReview;
        private final String reviewReason;
        private final boolean aiEnhanced;
        private final String aiModelVersion;
        private final long processingTimeMs;
        private final List<String> alertas;

        private HybridDecisionResult(Builder builder) {
            this.sessionToken           = builder.sessionToken;
            this.status                 = builder.status;
            this.confidenceScore        = builder.confidenceScore;
            this.reasoning              = builder.reasoning;
            this.missingStudies         = builder.missingStudies;
            this.deterministicOverrides = builder.deterministicOverrides;
            this.requiresHumanReview    = builder.requiresHumanReview;
            this.reviewReason           = builder.reviewReason;
            this.aiEnhanced             = builder.aiEnhanced;
            this.aiModelVersion         = builder.aiModelVersion;
            this.processingTimeMs       = builder.processingTimeMs;
            this.alertas                = builder.alertas;
        }

        public String getSessionToken()                   { return sessionToken; }
        public String getStatus()                         { return status; }
        public double getConfidenceScore()                { return confidenceScore; }
        public String getReasoning()                      { return reasoning; }
        public List<String> getMissingStudies()           { return missingStudies; }
        public List<String> getDeterministicOverrides()   { return deterministicOverrides; }
        public boolean isRequiresHumanReview()            { return requiresHumanReview; }
        public String getReviewReason()                   { return reviewReason; }
        public boolean isAiEnhanced()                     { return aiEnhanced; }
        public String getAiModelVersion()                 { return aiModelVersion; }
        public long getProcessingTimeMs()                 { return processingTimeMs; }
        public List<String> getAlertas()                  { return alertas; }

        public static Builder builder() { return new Builder(); }

        public static class Builder {
            private String sessionToken;
            private String status;
            private double confidenceScore;
            private String reasoning;
            private List<String> missingStudies;
            private List<String> deterministicOverrides;
            private boolean requiresHumanReview;
            private String reviewReason;
            private boolean aiEnhanced;
            private String aiModelVersion;
            private long processingTimeMs;
            private List<String> alertas;

            public Builder sessionToken(String v)                  { this.sessionToken = v; return this; }
            public Builder status(String v)                        { this.status = v; return this; }
            public Builder confidenceScore(double v)               { this.confidenceScore = v; return this; }
            public Builder reasoning(String v)                     { this.reasoning = v; return this; }
            public Builder missingStudies(List<String> v)          { this.missingStudies = v; return this; }
            public Builder deterministicOverrides(List<String> v)  { this.deterministicOverrides = v; return this; }
            public Builder requiresHumanReview(boolean v)          { this.requiresHumanReview = v; return this; }
            public Builder reviewReason(String v)                  { this.reviewReason = v; return this; }
            public Builder aiEnhanced(boolean v)                   { this.aiEnhanced = v; return this; }
            public Builder aiModelVersion(String v)                { this.aiModelVersion = v; return this; }
            public Builder processingTimeMs(long v)                { this.processingTimeMs = v; return this; }
            public Builder alertas(List<String> v)                 { this.alertas = v; return this; }

            public HybridDecisionResult build() { return new HybridDecisionResult(this); }
        }
    }
}
