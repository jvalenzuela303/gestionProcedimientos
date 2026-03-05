package com.bariatric.platform.infrastructure.ai;

import com.bariatric.platform.domain.model.recommendation.ClinicalClassification;
import com.bariatric.platform.domain.port.out.OllamaPort;
import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.MeterRegistry;
import io.micrometer.core.instrument.Timer;
import io.micrometer.core.instrument.Timer.Sample;
import io.github.resilience4j.circuitbreaker.annotation.CircuitBreaker;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.http.HttpStatusCode;
import org.springframework.stereotype.Service;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

import java.util.List;

/**
 * Infrastructure implementation of {@link OllamaPort}. Pure HTTP client — no clinical
 * semantics. Translates OllamaPort contract calls into HTTP requests to the local
 * Ollama REST API and returns raw text output.
 *
 * <p>This class has exactly ONE responsibility: communicate with Ollama over HTTP.
 * Clinical prompt construction, response parsing, fallback logic, and audit logging
 * are handled by {@link ClinicalAiService}.
 *
 * <p>Circuit breaker configuration (via Resilience4j application.yml):
 * <pre>
 * resilience4j.circuitbreaker.instances.ollama:
 *   failureRateThreshold: 50
 *   waitDurationInOpenState: 30s
 *   slidingWindowSize: 10
 *   permittedNumberOfCallsInHalfOpenState: 3
 * </pre>
 *
 * // SECURITY: This class never logs the content of prompts or responses.
 *              Only session_token, evaluation_type, status codes, and durations are logged.
 * // COMPLIANCE: HIPAA §164.312(e)(1) — all inference is localhost-bound.
 */
@Service
public class OllamaService implements OllamaPort {

    private static final Logger log = LoggerFactory.getLogger(OllamaService.class);

    private static final String CIRCUIT_BREAKER_NAME = "ollama";
    private static final String GENERATE_PATH = "/api/generate";
    private static final String TAGS_PATH = "/api/tags";

    private final RestClient restClient;
    private final ObjectMapper objectMapper;
    private final OllamaConfig.OllamaProperties properties;
    private final Counter inferenceCounter;
    private final Counter errorCounter;
    private final Timer inferenceTimer;
    private final Counter healthCounter;

    public OllamaService(
            @Qualifier("ollamaRestClient") RestClient restClient,
            @Qualifier("ollamaObjectMapper") ObjectMapper objectMapper,
            OllamaConfig.OllamaProperties properties,
            @Qualifier("ollamaInferenceCounter") Counter inferenceCounter,
            @Qualifier("ollamaErrorCounter") Counter errorCounter,
            @Qualifier("ollamaInferenceTimer") Timer inferenceTimer,
            @Qualifier("ollamaHealthCounter") Counter healthCounter) {

        this.restClient = restClient;
        this.objectMapper = objectMapper;
        this.properties = properties;
        this.inferenceCounter = inferenceCounter;
        this.errorCounter = errorCounter;
        this.inferenceTimer = inferenceTimer;
        this.healthCounter = healthCounter;
    }

    // =========================================================================
    // OllamaPort Implementation
    // =========================================================================

    /**
     * {@inheritDoc}
     *
     * <p>Sends a POST to {@code /api/generate} with the Llama 3 model, system prompt,
     * and anonymized patient prompt. The {@code stream} field is always {@code false}.
     *
     * <p>Circuit breaker name: "ollama". When OPEN, throws
     * {@link OllamaUnavailableException} immediately without making the HTTP call,
     * allowing {@link ClinicalAiService} to apply the deterministic fallback.
     *
     * @throws OllamaUnavailableException if Ollama is unreachable, times out,
     *                                    returns a non-2xx status, or the circuit is OPEN
     */
    @Override
    @CircuitBreaker(name = CIRCUIT_BREAKER_NAME, fallbackMethod = "generateRecommendationFallback")
    public String generateRecommendation(String anonymizedPrompt,
                                         ClinicalClassification classification,
                                         int maxTokens) {

        // Build request payload
        OllamaGenerateRequest request = new OllamaGenerateRequest(
                properties.getModel(),
                null,           // system prompt injected in the prompt text by ClinicalAiService
                anonymizedPrompt,
                false,
                new OllamaOptions(
                        properties.getTemperature(),
                        properties.getTopP(),
                        maxTokens > 0 ? maxTokens : properties.getNumPredict(),
                        properties.getRepeatPenalty()
                )
        );

        String requestJson;
        try {
            requestJson = objectMapper.writeValueAsString(request);
        } catch (JsonProcessingException e) {
            errorCounter.increment();
            throw new OllamaUnavailableException("Failed to serialize Ollama request: " + e.getMessage(), e);
        }

        // Measure inference duration
        Sample timerSample = Timer.start();

        try {
            log.debug("Sending inference request to Ollama — classification={}, model={}",
                    classification, properties.getModel());

            String rawResponse = restClient.post()
                    .uri(GENERATE_PATH)
                    .body(requestJson)
                    .retrieve()
                    .onStatus(HttpStatusCode::isError, (req, resp) -> {
                        throw new OllamaUnavailableException(
                                "Ollama returned HTTP error: " + resp.getStatusCode().value());
                    })
                    .body(String.class);

            if (rawResponse == null || rawResponse.isBlank()) {
                errorCounter.increment();
                throw new OllamaUnavailableException("Ollama returned empty response body");
            }

            // Extract the actual text from Ollama's /api/generate response envelope
            String extractedText = extractResponseText(rawResponse);

            inferenceCounter.increment();
            timerSample.stop(inferenceTimer);

            log.debug("Ollama inference completed — classification={}, responseLength={}",
                    classification, extractedText.length());

            return extractedText;

        } catch (ResourceAccessException e) {
            errorCounter.increment();
            timerSample.stop(inferenceTimer);
            // ResourceAccessException covers both connection refused and read timeout
            String errorType = e.getMessage() != null && e.getMessage().contains("timeout")
                    ? "TIMEOUT" : "CONNECTION_REFUSED";
            log.warn("Ollama not reachable — errorType={}, classification={}", errorType, classification);
            throw new OllamaUnavailableException("Ollama not reachable: " + e.getMessage(), e);

        } catch (RestClientException e) {
            errorCounter.increment();
            timerSample.stop(inferenceTimer);
            log.warn("Ollama HTTP client error — classification={}, error={}", classification, e.getMessage());
            throw new OllamaUnavailableException("Ollama HTTP error: " + e.getMessage(), e);
        }
    }

    /**
     * Circuit breaker fallback for {@link #generateRecommendation}.
     * Called by Resilience4j when the circuit is OPEN or on any exception escaping the main method.
     * Re-throws as {@link OllamaUnavailableException} so the caller can apply clinical fallback.
     *
     * @param anonymizedPrompt  the original prompt (unused in fallback)
     * @param classification    the evaluation type (used for logging)
     * @param maxTokens         unused in fallback
     * @param ex                the exception that triggered the fallback
     */
    @SuppressWarnings("unused") // Called by Resilience4j via reflection
    private String generateRecommendationFallback(String anonymizedPrompt,
                                                   ClinicalClassification classification,
                                                   int maxTokens,
                                                   Throwable ex) {
        log.warn("Ollama circuit breaker fallback activated — classification={}, reason={}",
                classification, ex.getMessage());
        errorCounter.increment();
        throw new OllamaUnavailableException(
                "Circuit breaker OPEN or Ollama unavailable for classification=" + classification
                + ": " + ex.getMessage(), ex);
    }

    /**
     * {@inheritDoc}
     *
     * <p>Performs a lightweight GET to {@code /api/tags} to verify Ollama is running
     * and has at least one model loaded. Does NOT verify that the specific configured
     * model ({@code bariatric.ollama.model}) is loaded; use {@link #getCurrentModelVersion()}
     * for that check.
     */
    @Override
    public boolean isAvailable() {
        try {
            String response = restClient.get()
                    .uri(TAGS_PATH)
                    .retrieve()
                    .onStatus(HttpStatusCode::isError, (req, resp) -> {
                        throw new RestClientException("Health check HTTP error: " + resp.getStatusCode());
                    })
                    .body(String.class);

            boolean available = response != null && !response.isBlank();
            healthCounter.increment();
            log.debug("Ollama health check — available={}", available);
            return available;

        } catch (Exception e) {
            healthCounter.increment();
            log.warn("Ollama health check failed — error={}", e.getMessage());
            return false;
        }
    }

    /**
     * {@inheritDoc}
     *
     * <p>Calls {@code GET /api/tags} and extracts the first model name from the response.
     * Returns the configured model tag as fallback if the response cannot be parsed.
     */
    @Override
    public String getCurrentModelVersion() {
        try {
            String tagsResponse = restClient.get()
                    .uri(TAGS_PATH)
                    .retrieve()
                    .body(String.class);

            if (tagsResponse == null || tagsResponse.isBlank()) {
                return properties.getModel() + " (unverified)";
            }

            OllamaTagsResponse tags = objectMapper.readValue(tagsResponse, OllamaTagsResponse.class);
            if (tags != null && tags.models() != null && !tags.models().isEmpty()) {
                return tags.models().get(0).name();
            }

            return properties.getModel() + " (tag parse failed)";

        } catch (Exception e) {
            log.debug("Could not retrieve current Ollama model version — error={}", e.getMessage());
            return properties.getModel() + " (unavailable)";
        }
    }

    // =========================================================================
    // Private Helpers
    // =========================================================================

    /**
     * Extracts the {@code response} field from Ollama's /api/generate JSON envelope.
     *
     * <p>Ollama /api/generate (non-streaming) returns a JSON object with a {@code response}
     * field containing the model's text output. This method parses that envelope and returns
     * only the text content.
     *
     * @param rawOllamaOutput the full JSON string from Ollama
     * @return the text content of the "response" field
     * @throws OllamaUnavailableException if the envelope cannot be parsed
     */
    private String extractResponseText(String rawOllamaOutput) {
        try {
            OllamaGenerateResponse envelope = objectMapper.readValue(
                    rawOllamaOutput, OllamaGenerateResponse.class);

            if (envelope == null || envelope.response() == null || envelope.response().isBlank()) {
                throw new OllamaUnavailableException(
                        "Ollama response envelope has empty 'response' field");
            }
            return envelope.response().trim();

        } catch (JsonProcessingException e) {
            throw new OllamaUnavailableException(
                    "Failed to parse Ollama generate response envelope: " + e.getMessage(), e);
        }
    }

    // =========================================================================
    // Internal DTOs — Ollama API Contracts
    // =========================================================================

    /**
     * Request payload for Ollama POST /api/generate (non-chat, non-streaming).
     *
     * <p>The system prompt is embedded in the main prompt by ClinicalAiService rather than
     * using the separate "system" field, to ensure the JSON output instruction is always
     * the last instruction before the patient context.
     */
    record OllamaGenerateRequest(
            @JsonProperty("model") String model,
            @JsonProperty("system") String system,
            @JsonProperty("prompt") String prompt,
            @JsonProperty("stream") boolean stream,
            @JsonProperty("options") OllamaOptions options
    ) {}

    /**
     * Generation options sent within the Ollama request payload.
     * Field names match Ollama's expected snake_case API parameter names.
     */
    record OllamaOptions(
            @JsonProperty("temperature") double temperature,
            @JsonProperty("top_p") double topP,
            @JsonProperty("num_predict") int numPredict,
            @JsonProperty("repeat_penalty") double repeatPenalty
    ) {}

    /**
     * Response envelope from Ollama POST /api/generate.
     * Only the {@code response} field is used; other fields are captured for logging only.
     */
    @JsonIgnoreProperties(ignoreUnknown = true)
    record OllamaGenerateResponse(
            @JsonProperty("model") String model,
            @JsonProperty("response") String response,
            @JsonProperty("done") boolean done,
            @JsonProperty("total_duration") Long totalDurationNs,
            @JsonProperty("eval_count") Integer evalCount
    ) {}

    /**
     * Response envelope from Ollama GET /api/tags.
     */
    @JsonIgnoreProperties(ignoreUnknown = true)
    record OllamaTagsResponse(
            @JsonProperty("models") List<OllamaModelInfo> models
    ) {}

    /**
     * Individual model metadata from the /api/tags response.
     */
    @JsonIgnoreProperties(ignoreUnknown = true)
    record OllamaModelInfo(
            @JsonProperty("name") String name,
            @JsonProperty("size") Long size,
            @JsonProperty("digest") String digest
    ) {}
}
