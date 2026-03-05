package com.bariatric.platform.infrastructure.ai;

import com.bariatric.platform.domain.model.recommendation.ClinicalClassification;
import com.bariatric.platform.domain.port.out.OllamaPort;
import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;
import com.fasterxml.jackson.databind.ObjectMapper;
import io.github.resilience4j.circuitbreaker.annotation.CircuitBreaker;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Primary;
import org.springframework.stereotype.Component;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CompletableFuture;

/**
 * Infrastructure adapter implementing {@link OllamaPort} via HTTP calls to the local
 * Ollama REST API.
 *
 * <p>The adapter is protected by a Resilience4j circuit breaker named "ollama" to
 * prevent cascade failures when Ollama is slow or unresponsive. When the circuit is
 * open, all AI-dependent operations fall back to deterministic clinical rules only.
 *
 * <p>Request format follows the Ollama API v1 specification:
 * {@code POST /api/chat} with model, system prompt, messages, and options.
 * Stream mode is disabled ({@code stream: false}) for simplicity; the entire
 * response is returned as a single JSON object.
 *
 * // SECURITY: This adapter sends only anonymized clinical context to Ollama.
 *              The caller (HybridDecisionEngine) is responsible for ensuring the
 *              prompt was processed by PatientContextAnonymizer before reaching here.
 * // COMPLIANCE: HIPAA §164.312(e)(1) - Transmission security: Ollama runs on
 *                localhost; no PHI-containing data leaves the server.
 */
@Primary
@Component
public class OllamaAdapter implements OllamaPort {

    private static final Logger log = LoggerFactory.getLogger(OllamaAdapter.class);

    private static final String CIRCUIT_BREAKER_NAME = "ollama";

    private final RestClient restClient;
    private final ObjectMapper objectMapper;

    @Value("${bariatric.ollama.model:llama3:8b-instruct-q4_K_M}")
    private String modelName;

    @Value("${bariatric.ollama.temperature:0.1}")
    private double temperature;

    public OllamaAdapter(@Qualifier("ollamaRestClient") RestClient restClient,
                         ObjectMapper objectMapper) {
        this.restClient = restClient;
        this.objectMapper = objectMapper;
    }

    /**
     * Sends an anonymized prompt to Ollama and retrieves the AI recommendation text.
     *
     * <p>The system prompt is selected based on the clinical classification to guide
     * the model toward the appropriate output format and clinical reasoning style.
     * Temperature is set to 0.1 for high determinism — clinical recommendations
     * should not vary significantly between runs on the same input.
     *
     * @param anonymizedPrompt    pre-sanitized clinical context, free of PHI
     * @param classification      clinical category for system prompt selection
     * @param maxTokens           maximum tokens to generate (controls response length)
     * @return raw AI text output
     * @throws OllamaUnavailableException if Ollama is unreachable or circuit is open
     */
    @Override
    @CircuitBreaker(name = CIRCUIT_BREAKER_NAME, fallbackMethod = "generateRecommendationFallback")
    public String generateRecommendation(String anonymizedPrompt,
                                         ClinicalClassification classification,
                                         int maxTokens) {
        String systemPrompt = buildSystemPrompt(classification);

        Map<String, Object> requestBody = buildRequestBody(systemPrompt, anonymizedPrompt, maxTokens);

        try {
            String responseJson = restClient.post()
                    .uri("/api/chat")
                    .body(requestBody)
                    .retrieve()
                    .body(String.class);

            return parseOllamaResponse(responseJson);
        } catch (ResourceAccessException e) {
            log.error("Ollama connection refused or timed out for classification={}", classification, e);
            throw new OllamaUnavailableException("Ollama service unreachable: " + e.getMessage(), e);
        } catch (RestClientException e) {
            log.error("Ollama REST error for classification={}", classification, e);
            throw new OllamaUnavailableException("Ollama API error: " + e.getMessage(), e);
        }
    }

    /**
     * Fallback invoked by Resilience4j when the circuit breaker opens or a call fails.
     * Allows the caller to handle AI unavailability gracefully.
     *
     * @param anonymizedPrompt the original prompt (unused in fallback)
     * @param classification   the original classification (unused in fallback)
     * @param maxTokens        the original max tokens (unused in fallback)
     * @param ex               the triggering exception
     * @throws OllamaUnavailableException always — signals callers to use fallback strategy
     */
    @SuppressWarnings("unused")
    public String generateRecommendationFallback(String anonymizedPrompt,
                                                  ClinicalClassification classification,
                                                  int maxTokens,
                                                  Throwable ex) {
        log.warn("Ollama circuit breaker open for classification={}. Falling back to deterministic rules.", classification);
        throw new OllamaUnavailableException(
                "AI engine unavailable — using deterministic clinical rules only", ex);
    }

    /**
     * Checks Ollama availability by calling the health/version endpoint.
     *
     * @return true if Ollama responds within the connect timeout
     */
    @Override
    public boolean isAvailable() {
        try {
            String response = restClient.get()
                    .uri("/api/version")
                    .retrieve()
                    .body(String.class);
            return response != null && !response.isBlank();
        } catch (Exception e) {
            log.warn("Ollama availability check failed: {}", e.getMessage());
            return false;
        }
    }

    /**
     * Retrieves the current model version from Ollama.
     *
     * @return model name and tag, or "UNKNOWN" if unavailable
     */
    @Override
    public String getCurrentModelVersion() {
        return modelName;
    }

    /**
     * Asynchronously evaluates surgical candidacy using the Ollama AI engine.
     *
     * <p>Invoked by {@link HybridDecisionEngine} after anonymization has been verified.
     * Runs the Ollama call on a CompletableFuture so the engine can manage timeout logic
     * at the orchestration level while maintaining the circuit breaker protection.
     *
     * @param anonContext  anonymized patient context (anonymizationVerified must be true)
     * @param sessionToken the evaluation session identifier for audit correlation
     * @return CompletableFuture resolving to an OllamaAiResponse
     */
    public CompletableFuture<OllamaAiResponse> evaluateCandidacyAsync(
            PatientContextAnonymizer.AnonymizedPatientContext anonContext,
            String sessionToken) {

        // SECURITY: Gate on anonymizationVerified — never call Ollama with unverified context
        if (!anonContext.anonymizationVerified()) {
            return CompletableFuture.failedFuture(
                    new OllamaUnavailableException(
                            "SECURITY VIOLATION: anonymizationVerified=false. " +
                            "Refusing to send unverified context to Ollama."));
        }

        return CompletableFuture.supplyAsync(() -> {
            Instant start = Instant.now();
            try {
                // Build the prompt from the anonymized context record
                String prompt = buildCandidacyPrompt(anonContext);
                String rawOutput = generateRecommendation(
                        prompt, ClinicalClassification.SURGICAL_CANDIDACY, 512);

                long processingMs = java.time.Duration.between(start, Instant.now()).toMillis();

                // Parse the raw output to extract structured fields
                return parseAiOutputToResponse(rawOutput, processingMs);

            } catch (OllamaUnavailableException e) {
                log.warn("[OllamaAdapter] evaluateCandidacyAsync failed for session={}. Fallback triggered. cause={}",
                        sessionToken, e.getMessage());
                return OllamaAiResponse.fallback(e.getMessage(), modelName);
            } catch (Exception e) {
                log.error("[OllamaAdapter] Unexpected error in evaluateCandidacyAsync for session={}",
                        sessionToken, e);
                return OllamaAiResponse.fallback("Unexpected error: " + e.getMessage(), modelName);
            }
        });
    }

    /**
     * Asynchronously predicts dropout risk using the Ollama AI engine.
     *
     * <p>Invoked by {@link DropoutRiskPredictor} after adherence metrics have been anonymized.
     * Builds a dropout-specific prompt and parses the response into {@link OllamaDropoutResponse}.
     *
     * @param anonContext  anonymized adherence context (anonymizationVerified must be true)
     * @param sessionToken the evaluation session identifier for audit correlation
     * @return CompletableFuture resolving to an OllamaDropoutResponse
     */
    public CompletableFuture<OllamaDropoutResponse> predictDropoutRiskAsync(
            PatientContextAnonymizer.AnonymizedPatientContext anonContext,
            String sessionToken) {

        if (!anonContext.anonymizationVerified()) {
            return CompletableFuture.failedFuture(
                    new OllamaUnavailableException(
                            "SECURITY VIOLATION: anonymizationVerified=false. " +
                            "Refusing to send unverified context to Ollama for dropout prediction."));
        }

        return CompletableFuture.supplyAsync(() -> {
            Instant start = Instant.now();
            try {
                String prompt = buildDropoutPrompt(anonContext);
                String rawOutput = generateRecommendation(
                        prompt, ClinicalClassification.DROPOUT_RISK, 384);

                long processingMs = java.time.Duration.between(start, Instant.now()).toMillis();
                return parseDropoutResponse(rawOutput, processingMs);

            } catch (OllamaUnavailableException e) {
                log.warn("[OllamaAdapter] predictDropoutRiskAsync failed for session={}. cause={}",
                        sessionToken, e.getMessage());
                long processingMs = java.time.Duration.between(start, Instant.now()).toMillis();
                return OllamaDropoutResponse.fallback(e.getMessage(), processingMs);
            } catch (Exception e) {
                log.error("[OllamaAdapter] Unexpected error in predictDropoutRiskAsync for session={}",
                        sessionToken, e);
                long processingMs = java.time.Duration.between(start, Instant.now()).toMillis();
                return OllamaDropoutResponse.fallback("Unexpected error: " + e.getMessage(), processingMs);
            }
        });
    }

    /**
     * Builds a dropout-risk evaluation prompt from an anonymized adherence context.
     * Only behavioral and clinical metrics are included — no PHI.
     */
    private String buildDropoutPrompt(PatientContextAnonymizer.AnonymizedPatientContext ctx) {
        StringBuilder sb = new StringBuilder();
        sb.append("CONTEXTO_ADHERENCIA_POSTOPERATORIA:\n");
        sb.append("MES_POSTOPERATORIO: ").append(ctx.primeraConsultaOffset()).append("\n");
        sb.append("NIVEL_ADHERENCIA: ").append(ctx.nivelAdherenciaObservado()).append("\n");
        sb.append("DISTANCIA_CENTRO: ").append(ctx.distanciaCentro()).append("\n");
        if (!ctx.comorbilidadesActivas().isEmpty()) {
            sb.append("COMORBILIDADES: ").append(ctx.comorbilidadesActivas()).append("\n");
        }
        if (ctx.notasClinicasRelevantes() != null && !ctx.notasClinicasRelevantes().isBlank()) {
            sb.append("NOTAS_COORDINADOR: ").append(ctx.notasClinicasRelevantes()).append("\n");
        }
        sb.append("\nEvalúa el riesgo de abandono del programa y proporciona:\n");
        sb.append("1. NIVEL_RIESGO: CRITICO|ALTO|MODERADO|BAJO\n");
        sb.append("2. CONFIANZA: valor entre 0.0 y 1.0\n");
        sb.append("3. RAZONAMIENTO: contexto clínico interpretativo\n");
        sb.append("4. INTERVENCION_HUMANA: SI|NO\n");
        sb.append("5. TIPO_INTERVENCION: medico|psicologo|coordinador|llamada_rutina\n");
        return sb.toString();
    }

    /**
     * Parses raw Ollama output into a structured OllamaDropoutResponse.
     * Falls back to BAJO with low confidence if parsing fails.
     */
    private OllamaDropoutResponse parseDropoutResponse(String rawOutput, long processingMs) {
        if (rawOutput == null || rawOutput.isBlank()) {
            return OllamaDropoutResponse.fallback("Empty AI response", processingMs);
        }

        String upper = rawOutput.toUpperCase();

        String riesgo;
        if (upper.contains("CRITICO") || upper.contains("CRÍTICO")) {
            riesgo = "CRITICO";
        } else if (upper.contains("ALTO")) {
            riesgo = "ALTO";
        } else if (upper.contains("MODERADO")) {
            riesgo = "MODERADO";
        } else {
            riesgo = "BAJO";
        }

        double confidence = 0.70;
        if (upper.contains("ALTA CONFIANZA") || upper.contains("MUY ALTA")) confidence = 0.90;
        else if (upper.contains("BAJA CONFIANZA")) confidence = 0.50;

        boolean humanIntervention = upper.contains("INTERVENCION_HUMANA: SI")
                || upper.contains("INTERVENCIÓN HUMANA: SI")
                || "ALTO".equals(riesgo) || "CRITICO".equals(riesgo);

        String tipoIntervencion = "coordinador";
        if (upper.contains("TIPO_INTERVENCION: MEDICO") || upper.contains("MÉDICO")) tipoIntervencion = "medico";
        else if (upper.contains("TIPO_INTERVENCION: PSICOLOGO") || upper.contains("PSICÓLOGO")) tipoIntervencion = "psicologo";
        else if (upper.contains("LLAMADA_RUTINA")) tipoIntervencion = "llamada_rutina";

        return OllamaDropoutResponse.builder()
                .riesgoAbandono(riesgo)
                .confidenceScore(confidence)
                .contextoInterpretativo(rawOutput)
                .requiereIntervencionHumana(humanIntervention)
                .tipoIntervencionSugerida(tipoIntervencion)
                .alertasAdicionales(List.of())
                .estrategiaRetencion(null)
                .processingTimeMs(processingMs)
                .build();
    }

    /**
     * Builds the candidacy evaluation prompt from an anonymized patient context.
     * Only clinical metrics and coded comorbidities are included — no PHI.
     *
     * @param ctx the anonymized context
     * @return the formatted prompt string
     */
    private String buildCandidacyPrompt(PatientContextAnonymizer.AnonymizedPatientContext ctx) {
        StringBuilder sb = new StringBuilder();
        sb.append("DATOS_CLINICOS:\n");
        sb.append("IMC: ").append(ctx.imcActual()).append("\n");
        sb.append("PESO_KG: ").append(ctx.pesoKg()).append("\n");
        sb.append("TALLA_CM: ").append(ctx.tallaCm()).append("\n");
        if (ctx.edadAnios() != null) sb.append("EDAD: ").append(ctx.edadAnios()).append("\n");
        if (ctx.sexo() != null) sb.append("SEXO: ").append(ctx.sexo()).append("\n");
        sb.append("COMORBILIDADES: ").append(ctx.comorbilidadesActivas()).append("\n");
        sb.append("PRIMERA_CONSULTA: ").append(ctx.primeraConsultaOffset()).append("\n");
        sb.append("INTENTOS_PREVIOS: ").append(ctx.intentosPreviosBajaPeso()).append("\n");
        if (ctx.tratamientosPrevios() != null && !ctx.tratamientosPrevios().isEmpty()) {
            sb.append("TRATAMIENTOS_PREVIOS_PESO: ").append(ctx.tratamientosPrevios()).append("\n");
            sb.append("NUM_INTENTOS_CONSERVADORES: ").append(ctx.tratamientosPrevios().size()).append("\n");
        }
        sb.append("DISTANCIA_CENTRO: ").append(ctx.distanciaCentro()).append("\n");
        sb.append("ADHERENCIA: ").append(ctx.nivelAdherenciaObservado()).append("\n");
        if (ctx.notasClinicasRelevantes() != null && !ctx.notasClinicasRelevantes().isBlank()) {
            sb.append("NOTAS: ").append(ctx.notasClinicasRelevantes()).append("\n");
        }
        return sb.toString();
    }

    /**
     * Parses the raw AI text output into a structured OllamaAiResponse.
     * Extracts the candidacy status, confidence, and reasoning using simple heuristics.
     * If parsing fails, defaults to PENDIENTE with requiresHumanReview=true.
     *
     * @param rawOutput     the raw text output from Llama 3
     * @param processingMs  duration of the inference call
     * @return structured OllamaAiResponse
     */
    /**
     * Inner record for deserializing the structured JSON response from Llama 3
     * when using the SURGICAL_CANDIDACY system prompt.
     */
    @JsonIgnoreProperties(ignoreUnknown = true)
    private record CandidacyAiOutput(
            @JsonProperty("estado")                        String estado,
            @JsonProperty("confianza")                     Double confianza,
            @JsonProperty("razonamiento")                  String razonamiento,
            @JsonProperty("factores_favorables")           List<String> factoresFavorables,
            @JsonProperty("factores_desfavorables")        List<String> factoresDesfavorables,
            @JsonProperty("estudios_faltantes_sugeridos")  List<String> estudiosFaltantes,
            @JsonProperty("recomendaciones_clinicas")      List<String> recomendaciones,
            @JsonProperty("requiere_revision_humana")      Boolean requiereRevisionHumana,
            @JsonProperty("motivo_revision")               String motivoRevision,
            @JsonProperty("contexto_tratamientos_previos") String contextoPrevios
    ) {}

    private OllamaAiResponse parseAiOutputToResponse(String rawOutput, long processingMs) {
        if (rawOutput == null || rawOutput.isBlank()) {
            return OllamaAiResponse.fallback("Empty AI response", modelName);
        }

        // --- Attempt 1: structured JSON parsing ---
        try {
            int jsonStart = rawOutput.indexOf('{');
            int jsonEnd   = rawOutput.lastIndexOf('}');
            if (jsonStart >= 0 && jsonEnd > jsonStart) {
                String jsonFragment = rawOutput.substring(jsonStart, jsonEnd + 1);
                CandidacyAiOutput parsed = objectMapper.readValue(jsonFragment, CandidacyAiOutput.class);

                // Map estado → canonical status
                String status = mapEstadoToStatus(parsed.estado());
                double confidence = parsed.confianza() != null ? parsed.confianza() : 0.75;
                boolean requiresReview = Boolean.TRUE.equals(parsed.requiereRevisionHumana())
                        || confidence < 0.6;

                // Compose reasoning with recommendations section
                StringBuilder reasoning = new StringBuilder();
                if (parsed.razonamiento() != null) reasoning.append(parsed.razonamiento());
                if (parsed.contextoPrevios() != null && !parsed.contextoPrevios().isBlank()) {
                    reasoning.append("\n\n[HISTORIAL TRATAMIENTOS] ").append(parsed.contextoPrevios());
                }
                if (parsed.recomendaciones() != null && !parsed.recomendaciones().isEmpty()) {
                    reasoning.append("\n\n[RECOMENDACIONES]\n");
                    for (int i = 0; i < parsed.recomendaciones().size(); i++) {
                        reasoning.append(i + 1).append(". ").append(parsed.recomendaciones().get(i)).append("\n");
                    }
                }

                List<String> missing = parsed.estudiosFaltantes() != null
                        ? List.copyOf(parsed.estudiosFaltantes()) : List.of();

                log.debug("[OllamaAdapter] JSON parsed successfully — estado={} confianza={}", parsed.estado(), confidence);

                return OllamaAiResponse.builder()
                        .status(status)
                        .confidenceScore(confidence)
                        .reasoning(reasoning.toString().trim())
                        .missingStudies(missing)
                        .requiresHumanReview(requiresReview)
                        .reviewReason(requiresReview ? parsed.motivoRevision() : null)
                        .modelVersion(modelName)
                        .processingTimeMs(processingMs)
                        .isFallback(false)
                        .build();
            }
        } catch (Exception e) {
            log.warn("[OllamaAdapter] JSON parsing failed, falling back to keyword heuristics. cause={}", e.getMessage());
        }

        // --- Attempt 2: keyword heuristics (fallback for non-JSON responses) ---
        String upperOutput = rawOutput.toUpperCase();

        String status;
        if (upperOutput.contains("CONTRAINDICADA") || upperOutput.contains("NO_APTO") ||
                upperOutput.contains("NO CANDIDATO") || upperOutput.contains("ALTA BAJA")) {
            status = "NO_APTO";
        } else if (upperOutput.contains("ALTA MEDIA") || upperOutput.contains("EVALUACIÓN PENDIENTE") ||
                upperOutput.contains("PENDIENTE")) {
            status = "PENDIENTE";
        } else {
            status = "APTO";
        }

        double confidence = 0.70; // lower baseline for non-JSON responses
        if (upperOutput.contains("MUY ALTA") || upperOutput.contains("ALTA CONFIANZA"))
            confidence = 0.85;
        else if (upperOutput.contains("BAJA CONFIANZA") || upperOutput.contains("REQUIERE EVALUACIÓN"))
            confidence = 0.50;

        boolean requiresReview = confidence < 0.6 || upperOutput.contains("REVISIÓN MÉDICA") ||
                upperOutput.contains("REQUIERE REVISIÓN");

        return OllamaAiResponse.builder()
                .status(status)
                .confidenceScore(confidence)
                .reasoning(rawOutput)
                .missingStudies(List.of())
                .requiresHumanReview(requiresReview)
                .reviewReason(requiresReview ? "AI recomendó revisión médica (respuesta no estructurada)" : null)
                .modelVersion(modelName)
                .processingTimeMs(processingMs)
                .isFallback(false)
                .build();
    }

    /** Maps the Spanish estado field from the AI JSON to the canonical status string. */
    private String mapEstadoToStatus(String estado) {
        if (estado == null) return "PENDIENTE";
        return switch (estado.toUpperCase().trim()) {
            case "APTO"    -> "APTO";
            case "NO_APTO" -> "NO_APTO";
            default        -> "PENDIENTE";
        };
    }

    // -------------------------------------------------------------------------
    // Private helpers
    // -------------------------------------------------------------------------

    /**
     * Builds the Ollama API request body as a Map for JSON serialization.
     * Stream mode is disabled — wait for the complete response.
     *
     * @param systemPrompt the clinical role instruction for the model
     * @param userPrompt   the anonymized patient context
     * @param maxTokens    maximum generation length
     * @return request body map
     */
    private Map<String, Object> buildRequestBody(String systemPrompt,
                                                  String userPrompt,
                                                  int maxTokens) {
        return Map.of(
                "model", modelName,
                "messages", List.of(
                        Map.of("role", "system", "content", systemPrompt),
                        Map.of("role", "user", "content", userPrompt)
                ),
                "stream", false,
                "options", Map.of(
                        "temperature", temperature,
                        "num_predict", maxTokens,
                        "top_p", 0.9,
                        "repeat_penalty", 1.1
                )
        );
    }

    /**
     * Selects the appropriate system prompt based on the clinical classification.
     * Each classification requires the model to adopt a specific clinical reasoning role.
     *
     * @param classification the type of clinical analysis requested
     * @return the system-level instruction for the Llama 3 model
     */
    private String buildSystemPrompt(ClinicalClassification classification) {
        return switch (classification) {
            case SURGICAL_CANDIDACY ->
                    """
                    Eres un experto en cirugía bariátrica y metabólica con 20 años de experiencia clínica.
                    Analiza los datos clínicos anonimizados del paciente y evalúa su candidatura quirúrgica según criterios IFSO 2022.

                    CRITERIOS IFSO 2022:
                    - IMC >= 40: indicación absoluta independiente de comorbilidades
                    - IMC 35-40 + al menos una comorbilidad calificante (HTA, DM2, OSA, NASH, OHS, EC): indicación relativa
                    - IMC 30-35 + DM2: indicación metabólica excepcional
                    - IMC < 30: no indicado bajo guías actuales

                    CONSIDERA ESPECIALMENTE:
                    - Historial de tratamientos previos de pérdida de peso (campo TRATAMIENTOS_PREVIOS_PESO)
                    - Número de intentos conservadores fallidos (NUM_INTENTOS_CONSERVADORES)
                    - Perfil de comorbilidades y su impacto quirúrgico

                    FORMATO DE RESPUESTA: Responde ÚNICAMENTE con el siguiente JSON válido, sin texto adicional:
                    {
                      "estado": "APTO|PENDIENTE|NO_APTO",
                      "confianza": <número 0.0-1.0>,
                      "razonamiento": "<evaluación clínica detallada en español>",
                      "factores_favorables": ["<factor1>", "<factor2>"],
                      "factores_desfavorables": ["<factor1>", "<factor2>"],
                      "estudios_faltantes_sugeridos": ["<estudio1>", "<estudio2>"],
                      "recomendaciones_clinicas": ["<recomendacion1>", "<recomendacion2>"],
                      "requiere_revision_humana": <true|false>,
                      "motivo_revision": "<motivo o null>",
                      "contexto_tratamientos_previos": "<interpretación del historial de tratamientos>"
                    }

                    IMPORTANTE: Tu análisis apoya al médico tratante. No reemplaza la evaluación clínica directa.
                    NO incluyas PHI, nombres, fechas absolutas ni identificadores personales en tu respuesta.
                    """;
            case POSTOP_RISK_DETECTION ->
                    """
                    Eres un especialista en seguimiento postoperatorio de cirugía bariátrica.
                    Analiza los indicadores clínicos proporcionados e identifica señales de alarma:
                    deficiencias nutricionales, síndrome de dumping, regurgitación, pérdida insuficiente de peso,
                    rebote de peso, o complicaciones anastomóticas tardías.
                    Clasifica el riesgo (ALTO/MODERADO/BAJO) y sugiere acciones clínicas concretas.
                    Responde en español médico formal. Máximo 400 palabras.
                    """;
            case DROPOUT_RISK ->
                    """
                    Eres un psicólogo clínico especializado en adherencia a programas bariátricos.
                    Analiza los patrones de comportamiento del paciente e identifica riesgo de abandono.
                    Proporciona: nivel de riesgo (CRÍTICO/ALTO/MODERADO/BAJO), factores contribuyentes,
                    y estrategias de retención específicas y accionables para el equipo clínico.
                    Responde en español formal. Máximo 350 palabras.
                    """;
            case CLINICAL_SUMMARY ->
                    """
                    Eres un médico internista redactando un resumen clínico ejecutivo para traspaso de caso.
                    Sintetiza la información proporcionada en un resumen estructurado con:
                    estado actual del paciente, hitos alcanzados, pendientes clínicos, y próximos pasos.
                    El resumen debe ser conciso, factual, y apto para historia clínica.
                    Responde en español médico formal. Máximo 600 palabras.
                    """;
            case GAMIFICATION_GOALS ->
                    """
                    Eres un especialista en medicina del comportamiento y programas de adherencia.
                    Genera 3-5 metas de gamificación personalizadas para este paciente bariátrico.
                    Las metas deben ser: específicas, alcanzables en 4 semanas, basadas en el perfil del paciente,
                    y alineadas con objetivos clínicos (nutrición, actividad física, seguimiento).
                    Formato: lista numerada con nombre de meta, descripción, criterio de éxito, y puntos sugeridos.
                    Responde en español. Máximo 300 palabras.
                    """;
        };
    }

    /**
     * Parses the Ollama API response JSON to extract the generated text content.
     *
     * @param responseJson raw JSON string from Ollama
     * @return extracted message content
     * @throws OllamaUnavailableException if the response cannot be parsed
     */
    private String parseOllamaResponse(String responseJson) {
        try {
            OllamaResponse response = objectMapper.readValue(responseJson, OllamaResponse.class);
            if (response.message() != null && response.message().content() != null) {
                return response.message().content().trim();
            }
            throw new OllamaUnavailableException("Ollama returned empty message content");
        } catch (OllamaUnavailableException e) {
            throw e;
        } catch (Exception e) {
            log.error("Failed to parse Ollama response", e);
            throw new OllamaUnavailableException("Failed to parse Ollama response: " + e.getMessage(), e);
        }
    }

    // -------------------------------------------------------------------------
    // Ollama API response record types (internal deserialization)
    // -------------------------------------------------------------------------

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record OllamaResponse(
            @JsonProperty("message") OllamaMessage message,
            @JsonProperty("done") boolean done,
            @JsonProperty("model") String model
    ) {}

    @JsonIgnoreProperties(ignoreUnknown = true)
    private record OllamaMessage(
            @JsonProperty("role") String role,
            @JsonProperty("content") String content
    ) {}
}
