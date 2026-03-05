package com.bariatric.platform.domain.port.out;

import com.bariatric.platform.domain.model.recommendation.ClinicalClassification;

/**
 * Outbound port defining the contract for communication with the local Llama 3 AI engine
 * via Ollama.
 *
 * <p>This port is defined in the domain layer and implemented in the infrastructure layer
 * ({@code OllamaAdapter}). The domain never depends on HTTP, REST, or any specific AI
 * framework — only on this interface.
 *
 * <p>Clinical Rationale: Isolating the AI engine behind a port allows the system to:
 * <ol>
 *   <li>Swap AI models (Llama 3 → future models) without domain changes</li>
 *   <li>Run the full test suite without a running Ollama instance</li>
 *   <li>Apply circuit breaking and fallback logic transparently in the adapter</li>
 * </ol>
 *
 * // SECURITY: The prompt passed to this port must already be anonymized by
 *              PatientContextAnonymizer before calling generateRecommendation().
 *              Raw PHI must never reach Ollama or any external service.
 * // COMPLIANCE: HIPAA §164.312(e)(1) - Transmission security: all communication
 *                with Ollama runs on localhost; no PHI leaves the server boundary.
 */
public interface OllamaPort {

    /**
     * Sends an anonymized clinical prompt to the Llama 3 model and retrieves the
     * AI-generated recommendation text.
     *
     * <p>The implementation applies a circuit breaker (Resilience4j) to handle
     * Ollama unavailability gracefully. A timeout of 120 seconds applies for
     * complex clinical summaries; simpler classifications may complete faster.
     *
     * @param anonymizedPrompt    the clinical context prompt, pre-sanitized of all PHI
     * @param classification      the clinical classification guiding system prompt selection
     * @param maxTokens           maximum number of tokens to generate (controls response length)
     * @return the raw text output from the AI model
     * @throws OllamaUnavailableException if Ollama is unreachable or the circuit breaker is open
     */
    String generateRecommendation(String anonymizedPrompt,
                                  ClinicalClassification classification,
                                  int maxTokens);

    /**
     * Checks whether the Ollama service is currently available and responsive.
     *
     * <p>Used by the hybrid decision engine to determine whether to include AI context
     * in candidacy evaluations or fall back to deterministic rules alone.
     *
     * @return true if Ollama is available and the configured model is loaded
     */
    boolean isAvailable();

    /**
     * Returns the version tag of the currently loaded Llama 3 model in Ollama.
     *
     * <p>This version is recorded in every {@code IaRecommendation} for audit trail
     * completeness. Clinical regulators may require knowledge of which model version
     * generated a specific recommendation.
     *
     * @return model version string (e.g., "llama3:8b-instruct-q4_K_M")
     */
    String getCurrentModelVersion();

    /**
     * Exception thrown when the Ollama service is unavailable or times out.
     * Callers should handle this by falling back to deterministic decision rules.
     */
    class OllamaUnavailableException extends RuntimeException {
        public OllamaUnavailableException(String message) {
            super(message);
        }

        public OllamaUnavailableException(String message, Throwable cause) {
            super(message, cause);
        }
    }
}
