package com.bariatric.platform.infrastructure.ai;

import com.fasterxml.jackson.databind.DeserializationFeature;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.SerializationFeature;
import com.fasterxml.jackson.datatype.jsr310.JavaTimeModule;
import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.MeterRegistry;
import io.micrometer.core.instrument.Timer;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.web.client.RestClient;

/**
 * Spring configuration for the Ollama REST client and supporting infrastructure beans.
 *
 * <p>Ollama runs locally on the same server as the platform backend, serving the Llama 3 model
 * for clinical AI recommendations. Configuration parameters are fully externalized via
 * {@link OllamaProperties} to support environment-specific tuning without code changes.
 *
 * <p>Timeout policy:
 * <ul>
 *   <li>Connect timeout: 5 seconds — Ollama on localhost should be immediately reachable;
 *       longer values indicate a service availability problem, not a slow response</li>
 *   <li>Read timeout: 120 seconds — complex clinical summaries on CPU-only hardware may require
 *       extended inference time; 45 seconds is sufficient when a GPU is available</li>
 * </ul>
 *
 * <p>Metrics instrumentation:
 * <ul>
 *   <li>{@code ollama.inference.total} — total inference requests by evaluation_type</li>
 *   <li>{@code ollama.inference.errors} — inference errors by error_type</li>
 *   <li>{@code ollama.inference.duration} — inference latency histogram by evaluation_type</li>
 *   <li>{@code ollama.health.checks} — health check invocations and results</li>
 * </ul>
 *
 * // SECURITY: Ollama endpoint must be localhost-only. If bariatric.ollama.base-url is configured
 *              to an external host, this MUST be flagged in security review. Anonymized patient
 *              data is still PHI-derived and must not leave the server boundary.
 * // COMPLIANCE: HIPAA §164.312(e)(1) - All AI inference runs on-premises.
 *               No data is transmitted to external AI APIs (OpenAI, Anthropic, Google, etc.).
 */
@Configuration
@EnableConfigurationProperties(OllamaConfig.OllamaProperties.class)
public class OllamaConfig {

    // -------------------------------------------------------------------------
    // RestClient Bean
    // -------------------------------------------------------------------------

    /**
     * Configures the RestClient bean used for all Ollama API calls.
     *
     * <p>Uses {@code SimpleClientHttpRequestFactory} for explicit timeout control.
     * The bean is named "ollamaRestClient" to disambiguate from other RestClient beans
     * in the application context.
     *
     * @param properties the externalized Ollama configuration properties
     * @return configured RestClient instance scoped to the Ollama base URL
     */
    @Bean(name = "ollamaRestClient")
    public RestClient ollamaRestClient(OllamaProperties properties) {
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(properties.getConnectTimeoutMs());
        factory.setReadTimeout(properties.getReadTimeoutMs());

        return RestClient.builder()
                .baseUrl(properties.getBaseUrl())
                .requestFactory(factory)
                .defaultHeader("Content-Type", "application/json")
                .defaultHeader("Accept", "application/json")
                .build();
    }

    // -------------------------------------------------------------------------
    // ObjectMapper Bean
    // -------------------------------------------------------------------------

    /**
     * Configures an ObjectMapper for Ollama JSON serialization/deserialization.
     *
     * <p>Key settings for clinical AI use:
     * <ul>
     *   <li>FAIL_ON_UNKNOWN_PROPERTIES = false: Ollama may add fields in future versions;
     *       unknown fields should be ignored rather than causing parse failures that would
     *       default the response to PENDIENTE_EVALUACION unnecessarily</li>
     *   <li>FAIL_ON_NULL_FOR_PRIMITIVES = false: AI models may omit optional fields</li>
     *   <li>JavaTimeModule: required for Instant serialization in audit records</li>
     * </ul>
     *
     * @return ObjectMapper configured for clinical AI JSON processing
     */
    @Bean(name = "ollamaObjectMapper")
    public ObjectMapper ollamaObjectMapper() {
        return new ObjectMapper()
                .registerModule(new JavaTimeModule())
                .disable(SerializationFeature.WRITE_DATES_AS_TIMESTAMPS)
                .disable(DeserializationFeature.FAIL_ON_UNKNOWN_PROPERTIES)
                .disable(DeserializationFeature.FAIL_ON_NULL_FOR_PRIMITIVES);
    }

    // -------------------------------------------------------------------------
    // Micrometer Metric Beans
    // -------------------------------------------------------------------------

    /**
     * Counter for total Ollama inference requests, tagged by evaluation type.
     *
     * <p>Usage tags:
     * <ul>
     *   <li>{@code evaluation_type}: SURGICAL_CANDIDACY, POSTOP_RISK_DETECTION, etc.</li>
     *   <li>{@code result}: SUCCESS, FALLBACK, CIRCUIT_OPEN</li>
     * </ul>
     *
     * @param registry Micrometer MeterRegistry (auto-injected by Spring Boot Actuator)
     * @return Counter bean for inference request counting
     */
    @Bean(name = "ollamaInferenceCounter")
    public Counter ollamaInferenceCounter(MeterRegistry registry) {
        return Counter.builder("ollama.inference.total")
                .description("Total number of Ollama inference requests")
                .tag("component", "clinical_ai")
                .register(registry);
    }

    /**
     * Counter for Ollama inference errors, tagged by error type.
     *
     * <p>Usage tags:
     * <ul>
     *   <li>{@code error_type}: CONNECTION_REFUSED, TIMEOUT, INVALID_JSON, CIRCUIT_OPEN</li>
     *   <li>{@code evaluation_type}: evaluation classification at time of error</li>
     * </ul>
     *
     * @param registry Micrometer MeterRegistry
     * @return Counter bean for inference error counting
     */
    @Bean(name = "ollamaErrorCounter")
    public Counter ollamaErrorCounter(MeterRegistry registry) {
        return Counter.builder("ollama.inference.errors")
                .description("Number of Ollama inference errors requiring fallback")
                .tag("component", "clinical_ai")
                .register(registry);
    }

    /**
     * Timer for Ollama inference latency measurement.
     *
     * <p>Records the full round-trip duration from HTTP request send to response
     * received and JSON parsed. This timer drives SLA alerting: if P95 latency
     * exceeds 90 seconds on CPU hardware, consider model quantization or GPU upgrade.
     *
     * <p>Usage tags (applied at record time via Timer.Sample):
     * <ul>
     *   <li>{@code evaluation_type}: classification type for latency breakdown</li>
     *   <li>{@code model}: exact model tag used (e.g., llama3:8b-instruct-q4_K_M)</li>
     * </ul>
     *
     * @param registry Micrometer MeterRegistry
     * @return Timer bean for inference latency tracking
     */
    @Bean(name = "ollamaInferenceTimer")
    public Timer ollamaInferenceTimer(MeterRegistry registry) {
        return Timer.builder("ollama.inference.duration")
                .description("Ollama inference latency in milliseconds")
                .tag("component", "clinical_ai")
                .publishPercentileHistogram()
                .register(registry);
    }

    /**
     * Counter for Ollama health check invocations and results.
     *
     * <p>Usage tags:
     * <ul>
     *   <li>{@code result}: AVAILABLE, UNAVAILABLE</li>
     * </ul>
     *
     * @param registry Micrometer MeterRegistry
     * @return Counter bean for health check tracking
     */
    @Bean(name = "ollamaHealthCounter")
    public Counter ollamaHealthCounter(MeterRegistry registry) {
        return Counter.builder("ollama.health.checks")
                .description("Ollama health check invocations")
                .tag("component", "clinical_ai")
                .register(registry);
    }

    // -------------------------------------------------------------------------
    // Configuration Properties
    // -------------------------------------------------------------------------

    /**
     * Externalized configuration properties for Ollama client tuning.
     *
     * <p>All properties are prefixed with {@code bariatric.ollama} in application.yml.
     *
     * <p>Example application.yml configuration:
     * <pre>
     * bariatric:
     *   ollama:
     *     base-url: http://localhost:11434
     *     connect-timeout-ms: 5000
     *     read-timeout-ms: 120000
     *     model: llama3:8b-instruct
     *     temperature: 0.1
     *     top-p: 0.9
     *     num-predict: 1024
     *     repeat-penalty: 1.1
     *     circuit-breaker:
     *       failure-rate-threshold: 50
     *       wait-duration-open-state-seconds: 30
     *       sliding-window-size: 10
     * </pre>
     *
     * // SECURITY: base-url must always resolve to localhost. Any non-localhost value
     *              must be rejected at startup in a production environment. This can be
     *              enforced with a @PostConstruct validation in this class if needed.
     */
    @ConfigurationProperties(prefix = "bariatric.ollama")
    public static class OllamaProperties {

        private String baseUrl = "http://localhost:11434";
        private int connectTimeoutMs = 5000;
        private int readTimeoutMs = 120000;
        private String model = "llama3:8b-instruct";
        private double temperature = 0.1;
        private double topP = 0.9;
        private int numPredict = 1024;
        private double repeatPenalty = 1.1;
        private CircuitBreakerProperties circuitBreaker = new CircuitBreakerProperties();

        public String getBaseUrl() { return baseUrl; }
        public void setBaseUrl(String baseUrl) { this.baseUrl = baseUrl; }

        public int getConnectTimeoutMs() { return connectTimeoutMs; }
        public void setConnectTimeoutMs(int connectTimeoutMs) { this.connectTimeoutMs = connectTimeoutMs; }

        public int getReadTimeoutMs() { return readTimeoutMs; }
        public void setReadTimeoutMs(int readTimeoutMs) { this.readTimeoutMs = readTimeoutMs; }

        public String getModel() { return model; }
        public void setModel(String model) { this.model = model; }

        public double getTemperature() { return temperature; }
        public void setTemperature(double temperature) { this.temperature = temperature; }

        public double getTopP() { return topP; }
        public void setTopP(double topP) { this.topP = topP; }

        public int getNumPredict() { return numPredict; }
        public void setNumPredict(int numPredict) { this.numPredict = numPredict; }

        public double getRepeatPenalty() { return repeatPenalty; }
        public void setRepeatPenalty(double repeatPenalty) { this.repeatPenalty = repeatPenalty; }

        public CircuitBreakerProperties getCircuitBreaker() { return circuitBreaker; }
        public void setCircuitBreaker(CircuitBreakerProperties circuitBreaker) {
            this.circuitBreaker = circuitBreaker;
        }

        /**
         * Resilience4j circuit breaker configuration for Ollama.
         * When the circuit is OPEN, all calls return the deterministic fallback immediately.
         */
        public static class CircuitBreakerProperties {
            private int failureRateThreshold = 50;
            private int waitDurationOpenStateSeconds = 30;
            private int slidingWindowSize = 10;

            public int getFailureRateThreshold() { return failureRateThreshold; }
            public void setFailureRateThreshold(int failureRateThreshold) {
                this.failureRateThreshold = failureRateThreshold;
            }

            public int getWaitDurationOpenStateSeconds() { return waitDurationOpenStateSeconds; }
            public void setWaitDurationOpenStateSeconds(int waitDurationOpenStateSeconds) {
                this.waitDurationOpenStateSeconds = waitDurationOpenStateSeconds;
            }

            public int getSlidingWindowSize() { return slidingWindowSize; }
            public void setSlidingWindowSize(int slidingWindowSize) {
                this.slidingWindowSize = slidingWindowSize;
            }
        }
    }
}
