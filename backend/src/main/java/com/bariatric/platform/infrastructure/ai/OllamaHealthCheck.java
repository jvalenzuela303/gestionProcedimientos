package com.bariatric.platform.infrastructure.ai;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.actuate.health.Health;
import org.springframework.boot.actuate.health.HealthIndicator;
import org.springframework.boot.actuate.health.Status;
import org.springframework.stereotype.Component;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Spring Boot Actuator HealthIndicator para el servicio Ollama local.
 *
 * Expone el endpoint: GET /actuator/health/ollama
 *
 * Estados posibles:
 *   UP              - Ollama responde correctamente en < 5 segundos
 *   OUT_OF_SERVICE  - Ollama no responde o responde con error
 *
 * IMPORTANTE: Este indicador NUNCA retorna Status.DOWN.
 * El sistema bariátrico degrada gracefully cuando Ollama no está disponible:
 * la evaluación cae al modo determinístico puro (reglas Java únicamente).
 * Un estado OUT_OF_SERVICE en Ollama NO debe hacer fallar el health del backend.
 *
 * Para lograr esto, registrar este HealthIndicator con la propiedad:
 *   management.endpoint.health.group.liveness.include=diskSpace,ping
 *   management.endpoint.health.group.readiness.include=diskSpace,ping,db
 * (no incluir 'ollama' en los grupos críticos de liveness/readiness)
 */
@Component("ollama")
public class OllamaHealthCheck implements HealthIndicator {

    private static final Logger log = LoggerFactory.getLogger(OllamaHealthCheck.class);

    private static final int    HEALTH_TIMEOUT_SECONDS = 5;
    private static final String HEALTH_PATH            = "/api/tags"; // Endpoint de Ollama que lista modelos disponibles

    @Value("${bariatric.ollama.enabled:false}")
    private boolean ollamaEnabled;

    @Value("${ollama.base-url:http://localhost:11434}")
    private String ollamaBaseUrl;

    @Value("${ollama.model:llama3:8b-instruct}")
    private String ollamaModel;

    private final HttpClient httpClient;

    public OllamaHealthCheck() {
        this.httpClient = HttpClient.newBuilder()
                .connectTimeout(Duration.ofSeconds(HEALTH_TIMEOUT_SECONDS))
                .build();
    }

    @Override
    public Health health() {
        if (!ollamaEnabled) {
            return Health.up()
                    .withDetail("mode", "disabled")
                    .withDetail("reason", "bariatric.ollama.enabled=false — modo determinístico activo")
                    .build();
        }
        Instant start = Instant.now();

        try {
            HttpRequest request = HttpRequest.newBuilder()
                    .uri(URI.create(ollamaBaseUrl + HEALTH_PATH))
                    .timeout(Duration.ofSeconds(HEALTH_TIMEOUT_SECONDS))
                    .GET()
                    .build();

            HttpResponse<String> response = httpClient.send(
                    request, HttpResponse.BodyHandlers.ofString());

            long responseMs = Duration.between(start, Instant.now()).toMillis();

            if (response.statusCode() == 200) {
                boolean modelLoaded = response.body().contains(ollamaModel.split(":")[0]);

                Map<String, Object> details = buildDetails(
                        ollamaBaseUrl, ollamaModel, responseMs, modelLoaded, response.statusCode());

                if (modelLoaded) {
                    log.debug("[OHC] Ollama UP. model={} responseMs={}", ollamaModel, responseMs);
                    return Health.up()
                            .withDetails(details)
                            .build();
                } else {
                    // Ollama responde pero el modelo específico puede no estar cargado
                    details.put("warning", "El modelo " + ollamaModel + " no fue encontrado en la lista de modelos. " +
                            "Ejecutar: ollama pull " + ollamaModel);
                    log.warn("[OHC] Ollama responde pero modelo no encontrado. model={} responseMs={}",
                            ollamaModel, responseMs);
                    return Health.status(Status.OUT_OF_SERVICE)
                            .withDetails(details)
                            .build();
                }

            } else {
                long responseMs2 = Duration.between(start, Instant.now()).toMillis();
                log.warn("[OHC] Ollama respondió con status inesperado. httpStatus={} responseMs={}",
                        response.statusCode(), responseMs2);

                return Health.status(Status.OUT_OF_SERVICE)
                        .withDetail("base_url", ollamaBaseUrl)
                        .withDetail("model", ollamaModel)
                        .withDetail("http_status", response.statusCode())
                        .withDetail("response_ms", responseMs2)
                        .withDetail("degraded_mode", true)
                        .withDetail("fallback_behavior",
                                "Evaluaciones clínicas usarán únicamente reglas determinísticas Java. " +
                                "Estado PENDIENTE_EVALUACION para casos que normalmente requerirían IA.")
                        .build();
            }

        } catch (java.net.ConnectException e) {
            long elapsedMs = Duration.between(start, Instant.now()).toMillis();
            log.warn("[OHC] Ollama no accesible (conexión rechazada). elapsedMs={}", elapsedMs);
            return buildOutOfServiceHealth(ollamaBaseUrl, ollamaModel, elapsedMs,
                    "Conexión rechazada — Ollama no está corriendo en " + ollamaBaseUrl +
                    ". Iniciar con: ollama serve");

        } catch (java.net.http.HttpTimeoutException e) {
            long elapsedMs = Duration.between(start, Instant.now()).toMillis();
            log.warn("[OHC] Ollama timeout superado. timeoutSec={} elapsedMs={}",
                    HEALTH_TIMEOUT_SECONDS, elapsedMs);
            return buildOutOfServiceHealth(ollamaBaseUrl, ollamaModel, elapsedMs,
                    "Timeout de " + HEALTH_TIMEOUT_SECONDS + "s superado. " +
                    "Ollama puede estar sobrecargado o el modelo está siendo cargado.");

        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            log.error("[OHC] Health check interrumpido", e);
            return buildOutOfServiceHealth(ollamaBaseUrl, ollamaModel, 0L,
                    "Health check interrumpido — revisar estado del servicio.");

        } catch (Exception e) {
            long elapsedMs = Duration.between(start, Instant.now()).toMillis();
            log.error("[OHC] Error inesperado en health check de Ollama. elapsedMs={}", elapsedMs, e);
            return buildOutOfServiceHealth(ollamaBaseUrl, ollamaModel, elapsedMs,
                    "Error inesperado: " + e.getClass().getSimpleName() + " — " + e.getMessage());
        }
    }

    // -------------------------------------------------------------------------
    // Helpers
    // -------------------------------------------------------------------------

    private Health buildOutOfServiceHealth(String baseUrl, String model, long elapsedMs, String reason) {
        return Health.status(Status.OUT_OF_SERVICE)
                .withDetails(Map.of(
                        "base_url",          baseUrl,
                        "model",             model,
                        "response_ms",       elapsedMs,
                        "degraded_mode",     true,
                        "reason",            reason,
                        "fallback_behavior",
                        "Evaluaciones clínicas en modo determinístico únicamente. " +
                        "Las evaluaciones que requieren IA serán marcadas como PENDIENTE_EVALUACION " +
                        "y escaladas a revisión humana automáticamente.",
                        "recovery_action",
                        "Verificar que Ollama esté corriendo: 'systemctl status ollama' o 'ollama serve'. " +
                        "Verificar que el modelo esté disponible: 'ollama list'."
                ))
                .build();
    }

    private Map<String, Object> buildDetails(
            String baseUrl, String model, long responseMs, boolean modelLoaded, int httpStatus) {

        Map<String, Object> details = new LinkedHashMap<>();
        details.put("base_url",      baseUrl);
        details.put("model",         model);
        details.put("model_loaded",  modelLoaded);
        details.put("response_ms",   responseMs);
        details.put("http_status",   httpStatus);
        details.put("degraded_mode", false);
        details.put("health_threshold_ms", HEALTH_TIMEOUT_SECONDS * 1000L);
        return details;
    }
}
