package com.bariatric.platform.infrastructure.ai;

import com.bariatric.platform.domain.service.DropoutRiskScoringService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.CompletableFuture;

/**
 * Pipeline completo de predicción de riesgo de abandono del programa bariátrico.
 *
 * Flujo:
 *   1. DropoutRiskScoringService calcula score determinístico (0-100)
 *   2. Si score > 30, se invoca IA para enriquecimiento contextual
 *   3. RetentionStrategyEngine selecciona estrategia de retención según score + contexto IA
 *   4. Se retorna DropoutRiskResult completo con nivel, estrategia y alertas
 *
 * Este predictor es ejecutado semanalmente por DropoutRiskScheduler para todos
 * los pacientes activos en el programa postoperatorio.
 *
 * Principio invariante: el score determinístico define el nivel de riesgo.
 * La IA enriquece la estrategia de retención pero no puede bajar el nivel de riesgo.
 */
@Service
public class DropoutRiskPredictor {

    private static final Logger log = LoggerFactory.getLogger(DropoutRiskPredictor.class);

    // Umbral a partir del cual se invoca la IA para enriquecimiento
    private static final int AI_ENRICHMENT_THRESHOLD = 30;

    // Umbrales de nivel de riesgo (coinciden con RetentionStrategyEngine)
    public static final int THRESHOLD_BAJO_MAX    = 30;
    public static final int THRESHOLD_MEDIO_MAX   = 60;
    public static final int THRESHOLD_ALTO_MAX    = 80;
    // CRITICO: > 80

    private final DropoutRiskScoringService scoringService;
    private final RetentionStrategyEngine strategyEngine;
    private final PatientContextAnonymizer anonymizer;
    private final OllamaAdapter ollamaAdapter;
    private final AiAuditService auditService;

    @Autowired
    public DropoutRiskPredictor(
            DropoutRiskScoringService scoringService,
            RetentionStrategyEngine strategyEngine,
            PatientContextAnonymizer anonymizer,
            OllamaAdapter ollamaAdapter,
            AiAuditService auditService) {

        this.scoringService = scoringService;
        this.strategyEngine = strategyEngine;
        this.anonymizer = anonymizer;
        this.ollamaAdapter = ollamaAdapter;
        this.auditService = auditService;
    }

    /**
     * Ejecuta el pipeline completo de predicción de abandono para un paciente.
     *
     * @param metrics Métricas de adherencia del paciente (ver PatientAdherenceMetrics)
     * @return        DropoutRiskResult con nivel, score, estrategia de retención y alertas
     */
    public DropoutRiskResult predict(PatientAdherenceMetrics metrics) {
        String sessionToken = UUID.randomUUID().toString();
        Instant start = Instant.now();

        log.info("[DRP] Iniciando predicción de abandono. session={} patientToken={}",
                sessionToken, metrics.getPatientToken());

        // PASO 1: Score determinístico
        DropoutRiskScoringService.DropoutRiskResult domainResult =
                scoringService.computeScore(toDropoutMetrics(metrics));
        ScoringResult scoringResult = new ScoringResult(
                domainResult.score(),
                domainResult.activeFactors(),
                java.util.Collections.emptyMap());
        int deterministicScore = scoringResult.totalScore();
        String deterministicLevel = resolveRiskLevel(deterministicScore);

        log.debug("[DRP] Score determinístico calculado. session={} score={} level={}",
                sessionToken, deterministicScore, deterministicLevel);

        // PASO 2: Enriquecimiento con IA si score supera umbral
        OllamaDropoutResponse aiContext = null;
        boolean aiEnhanced = false;

        if (deterministicScore > AI_ENRICHMENT_THRESHOLD) {
            aiContext = invokeAiEnrichment(metrics, scoringResult, sessionToken);
            aiEnhanced = (aiContext != null);
        }

        // PASO 3: Seleccionar estrategia de retención
        RetentionStrategyEngine.RetentionStrategy strategy = strategyEngine.selectStrategy(
                deterministicScore, deterministicLevel, aiContext);

        // PASO 4: Construir resultado final
        long processingMs = Instant.now().toEpochMilli() - start.toEpochMilli();

        return buildResult(
                metrics, scoringResult, deterministicScore, deterministicLevel,
                aiContext, aiEnhanced, strategy, sessionToken, processingMs);
    }

    // -------------------------------------------------------------------------
    // Enriquecimiento con IA
    // -------------------------------------------------------------------------

    private OllamaDropoutResponse invokeAiEnrichment(
            PatientAdherenceMetrics metrics,
            ScoringResult scoringResult,
            String sessionToken) {

        try {
            // Anonimizar métricas antes de enviar a Ollama
            PatientContextAnonymizer.AnonymizedPatientContext anonContext = anonymizer.anonymizeAdherenceMetrics(
                    metrics, scoringResult, sessionToken);

            auditService.recordPreInference(sessionToken, anonContext.getIncludedFieldNames());

            CompletableFuture<OllamaDropoutResponse> future =
                    ollamaAdapter.predictDropoutRiskAsync(anonContext, sessionToken);

            OllamaDropoutResponse response = future.get();

            auditService.recordPostInference(sessionToken,
                    response.getProcessingTimeMs(),
                    response.getConfidenceScore(),
                    response.isRequiereIntervencionHumana());

            log.info("[DRP] Enriquecimiento IA completado. session={} aiLevel={} confidence={}",
                    sessionToken, response.getRiesgoAbandono(), response.getConfidenceScore());

            return response;

        } catch (Exception e) {
            log.warn("[DRP] Ollama no disponible para enriquecimiento. session={} cause={}",
                    sessionToken, e.getMessage());
            auditService.recordAiUnavailable(sessionToken, e.getMessage());
            return null; // Degradar gracefully: usar solo score determinístico
        }
    }

    // -------------------------------------------------------------------------
    // Resolución de nivel de riesgo
    // -------------------------------------------------------------------------

    /**
     * El nivel de riesgo SIEMPRE se determina por el score determinístico.
     * La IA no puede reducir el nivel; solo puede contribuir a enriquecer la estrategia.
     */
    public String resolveRiskLevel(int score) {
        if (score <= THRESHOLD_BAJO_MAX)  return "BAJO";
        if (score <= THRESHOLD_MEDIO_MAX) return "MEDIO";
        if (score <= THRESHOLD_ALTO_MAX)  return "ALTO";
        return "CRITICO";
    }

    // -------------------------------------------------------------------------
    // Construcción del resultado
    // -------------------------------------------------------------------------

    private DropoutRiskResult buildResult(
            PatientAdherenceMetrics metrics,
            ScoringResult scoringResult,
            int finalScore,
            String riskLevel,
            OllamaDropoutResponse aiContext,
            boolean aiEnhanced,
            RetentionStrategyEngine.RetentionStrategy strategy,
            String sessionToken,
            long processingMs) {

        boolean requiresHumanIntervention = isHumanInterventionRequired(
                riskLevel, aiContext, metrics);

        List<String> alertas = buildAlerts(metrics, scoringResult, riskLevel, aiContext);

        String aiReasoning = aiContext != null ? aiContext.getContextoInterpretativo() : null;
        String combinedReasoning = buildCombinedReasoning(scoringResult, aiReasoning, riskLevel);

        return DropoutRiskResult.builder()
                .sessionToken(sessionToken)
                .patientToken(metrics.getPatientToken())
                .riskLevel(riskLevel)
                .deterministicScore(finalScore)
                .confidenceScore(aiEnhanced ? aiContext.getConfidenceScore() : 0.85)
                .scoringBreakdown(scoringResult.factors())
                .reasoning(combinedReasoning)
                .retentionStrategy(strategy)
                .requiresHumanIntervention(requiresHumanIntervention)
                .humanInterventionType(resolveInterventionType(riskLevel, aiContext))
                .alertas(alertas)
                .aiEnhanced(aiEnhanced)
                .processingTimeMs(processingMs)
                .build();
    }

    private boolean isHumanInterventionRequired(
            String riskLevel,
            OllamaDropoutResponse aiContext,
            PatientAdherenceMetrics metrics) {

        // Siempre requerido para ALTO y CRITICO
        if ("ALTO".equals(riskLevel) || "CRITICO".equals(riskLevel)) return true;

        // Requerido si la IA lo indica explícitamente
        if (aiContext != null && aiContext.isRequiereIntervencionHumana()) return true;

        // Requerido si el estado psicológico es severo en cualquier nivel
        if ("SEVERA_ALTERACION".equals(metrics.getEstadoPsicologico())) return true;

        // Requerido si hay evento vital reciente con score moderado
        if (metrics.isEventoVitalReciente() && "MEDIO".equals(riskLevel)) return true;

        return false;
    }

    private String resolveInterventionType(String riskLevel, OllamaDropoutResponse aiContext) {
        if (aiContext != null && aiContext.getTipoIntervencionSugerida() != null) {
            return aiContext.getTipoIntervencionSugerida();
        }
        return switch (riskLevel) {
            case "BAJO"    -> "llamada_rutina";
            case "MEDIO"   -> "coordinador";
            case "ALTO"    -> "psicologo";
            case "CRITICO" -> "medico";
            default        -> "coordinador";
        };
    }

    private List<String> buildAlerts(
            PatientAdherenceMetrics metrics,
            ScoringResult scoringResult,
            String riskLevel,
            OllamaDropoutResponse aiContext) {

        List<String> alerts = new ArrayList<>();

        if ("ALTO".equals(riskLevel)) {
            alerts.add("ALERTA_ALTA: paciente en riesgo alto de abandono — derivar a psicólogo");
        }
        if ("CRITICO".equals(riskLevel)) {
            alerts.add("ALERTA_CRITICA: intervención inmediata requerida — contactar médico tratante en 24-48h");
        }
        if (metrics.getDiasSinControl() > 60) {
            alerts.add("Sin control médico por más de 60 días");
        }
        if (metrics.getDiasSinAbrirApp() > 30) {
            alerts.add("Sin actividad en aplicación por más de 30 días");
        }
        if ("SIN_RED".equals(metrics.getSoporteSocial()) && !"BAJO".equals(riskLevel)) {
            alerts.add("Paciente sin red de soporte social documentada");
        }
        if (aiContext != null && aiContext.getAlertasAdicionales() != null) {
            alerts.addAll(aiContext.getAlertasAdicionales());
        }

        return alerts;
    }

    private String buildCombinedReasoning(ScoringResult scoring, String aiReasoning, String level) {
        StringBuilder sb = new StringBuilder();
        sb.append(String.format(
                "[SCORE DETERMINÍSTICO: %d — Nivel %s] Factores contribuyentes: %s",
                scoring.totalScore(), level, String.join(", ", scoring.factors())));

        if (aiReasoning != null && !aiReasoning.isBlank()) {
            sb.append("\n\n[CONTEXTO IA] ").append(aiReasoning);
        }
        return sb.toString();
    }

    // -------------------------------------------------------------------------
    // Domain metric conversion
    // -------------------------------------------------------------------------

    /** Converts infrastructure adherence metrics to domain scoring input. */
    private DropoutRiskScoringService.PatientDropoutMetrics toDropoutMetrics(PatientAdherenceMetrics m) {
        boolean systematicAbsence = "SISTEMATICO".equals(m.getPatronInasistencia())
                || "FRECUENTE".equals(m.getPatronInasistencia());
        boolean weightRegain = m.getTendenciaPeso() != null
                && m.getTendenciaPeso().startsWith("REBOTE");
        boolean emotionalRisk = "SEVERA_ALTERACION".equals(m.getEstadoPsicologico())
                || "MODERADA_ALTERACION".equals(m.getEstadoPsicologico());
        return new DropoutRiskScoringService.PatientDropoutMetrics(
                m.getDiasSinControl(),
                m.getPorcentajeCumplimiento(),
                systematicAbsence,
                weightRegain,
                m.getDiasSinAbrirApp(),
                emotionalRisk);
    }

    // =========================================================================
    // Clases de datos
    // =========================================================================

    /**
     * Métricas de adherencia del paciente para el predictor de abandono.
     * Todos los campos son anonimizados antes de cualquier log o transmisión a Ollama.
     */
    public static class PatientAdherenceMetrics {

        private final String patientToken;           // Token anonimizado PACIENTE_XXXXXXXX
        private final int diasSinControl;            // Días desde último control médico
        private final double porcentajeCumplimiento; // % controles completados / programados (0-100)
        private final int hitos_postop_completados;  // Cantidad de hitos postop completados
        private final int hitos_postop_totales;      // Total de hitos postop programados
        private final String patronInasistencia;     // NINGUNO|OCASIONAL|FRECUENTE|SISTEMATICO
        private final String tendenciaPeso;          // PERDIDA_ACTIVA|MESETA|REBOTE_LEVE|REBOTE_MODERADO|REBOTE_SEVERO
        private final double velocidadPerdidaPesoKgMes; // kg/mes en último período
        private final int diasSinAbrirApp;           // Días sin actividad en la app
        private final String estadoPsicologico;      // ESTABLE|LEVE_ALTERACION|MODERADA_ALTERACION|SEVERA_ALTERACION|NO_EVALUADO
        private final String distanciaCentro;        // MENOS_10KM|10_30KM|30_60KM|60_100KM|MAS_100KM
        private final String soporteSocial;          // ALTO|MODERADO|BAJO|SIN_RED
        private final int mesPostoperatorio;
        private final String tipoCirugia;
        private final List<String> comorbilidadesActivas;
        private final boolean eventoVitalReciente;
        private final String notasCoordinador;       // Texto libre anonimizado

        private PatientAdherenceMetrics(Builder b) {
            this.patientToken                = b.patientToken;
            this.diasSinControl              = b.diasSinControl;
            this.porcentajeCumplimiento      = b.porcentajeCumplimiento;
            this.hitos_postop_completados    = b.hitosPostopCompletados;
            this.hitos_postop_totales        = b.hitosPostopTotales;
            this.patronInasistencia          = b.patronInasistencia;
            this.tendenciaPeso               = b.tendenciaPeso;
            this.velocidadPerdidaPesoKgMes   = b.velocidadPerdidaPesoKgMes;
            this.diasSinAbrirApp             = b.diasSinAbrirApp;
            this.estadoPsicologico           = b.estadoPsicologico;
            this.distanciaCentro             = b.distanciaCentro;
            this.soporteSocial               = b.soporteSocial;
            this.mesPostoperatorio           = b.mesPostoperatorio;
            this.tipoCirugia                 = b.tipoCirugia;
            this.comorbilidadesActivas       = b.comorbilidadesActivas;
            this.eventoVitalReciente         = b.eventoVitalReciente;
            this.notasCoordinador            = b.notasCoordinador;
        }

        public String getPatientToken()                    { return patientToken; }
        public int getDiasSinControl()                     { return diasSinControl; }
        public double getPorcentajeCumplimiento()          { return porcentajeCumplimiento; }
        public int getHitosPostopCompletados()             { return hitos_postop_completados; }
        public int getHitosPostopTotales()                 { return hitos_postop_totales; }
        public String getPatronInasistencia()              { return patronInasistencia; }
        public String getTendenciaPeso()                   { return tendenciaPeso; }
        public double getVelocidadPerdidaPesoKgMes()       { return velocidadPerdidaPesoKgMes; }
        public int getDiasSinAbrirApp()                    { return diasSinAbrirApp; }
        public String getEstadoPsicologico()               { return estadoPsicologico; }
        public String getDistanciaCentro()                 { return distanciaCentro; }
        public String getSoporteSocial()                   { return soporteSocial; }
        public int getMesPostoperatorio()                  { return mesPostoperatorio; }
        public String getTipoCirugia()                     { return tipoCirugia; }
        public List<String> getComorbilidadesActivas()     { return comorbilidadesActivas; }
        public boolean isEventoVitalReciente()             { return eventoVitalReciente; }
        public String getNotasCoordinador()                { return notasCoordinador; }

        public static Builder builder() { return new Builder(); }

        public static class Builder {
            private String patientToken;
            private int diasSinControl;
            private double porcentajeCumplimiento;
            private int hitosPostopCompletados;
            private int hitosPostopTotales;
            private String patronInasistencia;
            private String tendenciaPeso;
            private double velocidadPerdidaPesoKgMes;
            private int diasSinAbrirApp;
            private String estadoPsicologico;
            private String distanciaCentro;
            private String soporteSocial;
            private int mesPostoperatorio;
            private String tipoCirugia;
            private List<String> comorbilidadesActivas = new ArrayList<>();
            private boolean eventoVitalReciente;
            private String notasCoordinador;

            public Builder patientToken(String v)                  { this.patientToken = v; return this; }
            public Builder diasSinControl(int v)                   { this.diasSinControl = v; return this; }
            public Builder porcentajeCumplimiento(double v)        { this.porcentajeCumplimiento = v; return this; }
            public Builder hitosPostopCompletados(int v)           { this.hitosPostopCompletados = v; return this; }
            public Builder hitosPostopTotales(int v)               { this.hitosPostopTotales = v; return this; }
            public Builder patronInasistencia(String v)            { this.patronInasistencia = v; return this; }
            public Builder tendenciaPeso(String v)                 { this.tendenciaPeso = v; return this; }
            public Builder velocidadPerdidaPesoKgMes(double v)     { this.velocidadPerdidaPesoKgMes = v; return this; }
            public Builder diasSinAbrirApp(int v)                  { this.diasSinAbrirApp = v; return this; }
            public Builder estadoPsicologico(String v)             { this.estadoPsicologico = v; return this; }
            public Builder distanciaCentro(String v)               { this.distanciaCentro = v; return this; }
            public Builder soporteSocial(String v)                 { this.soporteSocial = v; return this; }
            public Builder mesPostoperatorio(int v)                { this.mesPostoperatorio = v; return this; }
            public Builder tipoCirugia(String v)                   { this.tipoCirugia = v; return this; }
            public Builder comorbilidadesActivas(List<String> v)   { this.comorbilidadesActivas = v; return this; }
            public Builder eventoVitalReciente(boolean v)          { this.eventoVitalReciente = v; return this; }
            public Builder notasCoordinador(String v)              { this.notasCoordinador = v; return this; }

            public PatientAdherenceMetrics build() { return new PatientAdherenceMetrics(this); }
        }
    }

    /**
     * Resultado de puntuación determinística con desglose por factor.
     */
    public record ScoringResult(
            int totalScore,
            List<String> factors,
            Map<String, Integer> factorBreakdown) {}

    /**
     * Resultado completo de predicción de abandono.
     */
    public static class DropoutRiskResult {

        private final String sessionToken;
        private final String patientToken;
        private final String riskLevel;
        private final int deterministicScore;
        private final double confidenceScore;
        private final List<String> scoringBreakdown;
        private final String reasoning;
        private final RetentionStrategyEngine.RetentionStrategy retentionStrategy;
        private final boolean requiresHumanIntervention;
        private final String humanInterventionType;
        private final List<String> alertas;
        private final boolean aiEnhanced;
        private final long processingTimeMs;

        private DropoutRiskResult(Builder b) {
            this.sessionToken             = b.sessionToken;
            this.patientToken             = b.patientToken;
            this.riskLevel                = b.riskLevel;
            this.deterministicScore       = b.deterministicScore;
            this.confidenceScore          = b.confidenceScore;
            this.scoringBreakdown         = b.scoringBreakdown;
            this.reasoning                = b.reasoning;
            this.retentionStrategy        = b.retentionStrategy;
            this.requiresHumanIntervention = b.requiresHumanIntervention;
            this.humanInterventionType    = b.humanInterventionType;
            this.alertas                  = b.alertas;
            this.aiEnhanced               = b.aiEnhanced;
            this.processingTimeMs         = b.processingTimeMs;
        }

        public String getSessionToken()                  { return sessionToken; }
        public String getPatientToken()                  { return patientToken; }
        public String getRiskLevel()                     { return riskLevel; }
        public int getDeterministicScore()               { return deterministicScore; }
        public double getConfidenceScore()               { return confidenceScore; }
        public List<String> getScoringBreakdown()        { return scoringBreakdown; }
        public String getReasoning()                     { return reasoning; }
        public RetentionStrategyEngine.RetentionStrategy getRetentionStrategy()  { return retentionStrategy; }
        public boolean isRequiresHumanIntervention()     { return requiresHumanIntervention; }
        public String getHumanInterventionType()         { return humanInterventionType; }
        public List<String> getAlertas()                 { return alertas; }
        public boolean isAiEnhanced()                    { return aiEnhanced; }
        public long getProcessingTimeMs()                { return processingTimeMs; }

        public static Builder builder() { return new Builder(); }

        public static class Builder {
            private String sessionToken;
            private String patientToken;
            private String riskLevel;
            private int deterministicScore;
            private double confidenceScore;
            private List<String> scoringBreakdown;
            private String reasoning;
            private RetentionStrategyEngine.RetentionStrategy retentionStrategy;
            private boolean requiresHumanIntervention;
            private String humanInterventionType;
            private List<String> alertas;
            private boolean aiEnhanced;
            private long processingTimeMs;

            public Builder sessionToken(String v)                    { this.sessionToken = v; return this; }
            public Builder patientToken(String v)                    { this.patientToken = v; return this; }
            public Builder riskLevel(String v)                       { this.riskLevel = v; return this; }
            public Builder deterministicScore(int v)                 { this.deterministicScore = v; return this; }
            public Builder confidenceScore(double v)                 { this.confidenceScore = v; return this; }
            public Builder scoringBreakdown(List<String> v)          { this.scoringBreakdown = v; return this; }
            public Builder reasoning(String v)                       { this.reasoning = v; return this; }
            public Builder retentionStrategy(RetentionStrategyEngine.RetentionStrategy v)    { this.retentionStrategy = v; return this; }
            public Builder requiresHumanIntervention(boolean v)      { this.requiresHumanIntervention = v; return this; }
            public Builder humanInterventionType(String v)           { this.humanInterventionType = v; return this; }
            public Builder alertas(List<String> v)                   { this.alertas = v; return this; }
            public Builder aiEnhanced(boolean v)                     { this.aiEnhanced = v; return this; }
            public Builder processingTimeMs(long v)                  { this.processingTimeMs = v; return this; }

            public DropoutRiskResult build() { return new DropoutRiskResult(this); }
        }
    }
}
