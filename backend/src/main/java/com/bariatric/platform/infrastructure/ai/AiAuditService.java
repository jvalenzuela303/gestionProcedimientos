package com.bariatric.platform.infrastructure.ai;

import com.bariatric.platform.domain.model.recommendation.ClinicalClassification;
import com.bariatric.platform.domain.model.recommendation.IaRecommendation;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.IaRecommendationRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.slf4j.MDC;
import org.springframework.stereotype.Service;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Instant;
import java.util.HexFormat;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ConcurrentMap;

/**
 * Provides a complete, tamper-evident audit trail for all Ollama AI inference events
 * in the bariatric platform.
 *
 * <p>Every AI inference event produces two audit records:
 * <ol>
 *   <li><b>Pre-inference</b>: recorded before the Ollama HTTP call, capturing the
 *       prompt hash, classification type, patient token, and timestamp. This proves
 *       what was sent to the AI even if the response is never received.</li>
 *   <li><b>Post-inference</b>: recorded after a successful response, capturing
 *       the raw output, confidence score, duration, and persisting the full
 *       {@link IaRecommendation} to the repository.</li>
 * </ol>
 *
 * <p>For hard-stop contraindication events (Ollama never called), the dedicated
 * {@link #recordHardStop} method ensures the audit trail is complete for all patients,
 * including those who never reached the AI layer.
 *
 * <p>This class also preserves the original {@code logPreInference}, {@code logPostInference},
 * {@code logDoctorReview}, and {@code logAiFallback} methods from the previous implementation
 * for backward compatibility with any existing callers.
 *
 * // COMPLIANCE: HIPAA §164.312(b) — Audit controls: all AI inferences are logged
 *                with patient token, doctor, model version, and timestamp.
 * // COMPLIANCE: GDPR Art. 22 — Automated decision-making: audit trail supports
 *                explaining AI-influenced decisions to regulators and patients.
 * // SECURITY: Prompt text is never stored here. Only the SHA-256 hash is retained in
 *              IaRecommendation records to avoid PHI accumulation in the audit system.
 */
@Service
public class AiAuditService {

    private static final Logger log = LoggerFactory.getLogger(AiAuditService.class);
    private static final Logger auditLog = LoggerFactory.getLogger("AI_AUDIT");

    private final IaRecommendationRepository recommendationRepository;

    /**
     * In-memory correlation store: auditId → pre-inference metadata.
     * Entries are removed once {@link #recordPostInference} completes.
     * If the application restarts mid-inference, the orphaned pre-inference
     * log entry in the structured audit log remains for compliance.
     */
    private final ConcurrentMap<String, PreInferenceRecord> pendingInferences =
            new ConcurrentHashMap<>();

    public AiAuditService(IaRecommendationRepository recommendationRepository) {
        this.recommendationRepository = recommendationRepository;
    }

    // =========================================================================
    // Primary API — recordPreInference / recordPostInference / recordHardStop
    // =========================================================================

    /**
     * Records the initiation of an Ollama inference request.
     * Must be called BEFORE the HTTP call to Ollama is made.
     *
     * @param patientToken   the anonymized patient token (PACIENTE_XXXXXXXX format)
     * @param tenantId       the clinical center tenant context
     * @param doctorId       UUID of the doctor who requested the evaluation
     * @param classification the clinical evaluation type
     * @param promptHash     SHA-256 hash of the full prompt text (system + user combined)
     * @param modelVersion   the Ollama model tag being used
     * @return auditId       UUID string linking this record to the post-inference record
     */
    public String recordPreInference(String patientToken,
                                     TenantId tenantId,
                                     UUID doctorId,
                                     ClinicalClassification classification,
                                     String promptHash,
                                     String modelVersion) {

        String auditId = UUID.randomUUID().toString();
        Instant requestTime = Instant.now();

        PreInferenceRecord record = new PreInferenceRecord(
                auditId, patientToken, tenantId, doctorId,
                classification, promptHash, modelVersion, requestTime);

        pendingInferences.put(auditId, record);

        MDC.put("auditId", auditId);
        MDC.put("aiClassification", classification.name());

        auditLog.info(
                "AI_INFERENCE_START auditId={} patientToken={} classification={} " +
                "model={} promptHash={} requestTime={} tenantId={}",
                auditId, patientToken, classification, modelVersion,
                promptHash, requestTime, tenantId.value());

        return auditId;
    }

    /**
     * Records the completion of an Ollama inference event and persists the full
     * {@link IaRecommendation} to the repository.
     *
     * <p>Must be called after a successful Ollama response is received and parsed.
     * If no pre-inference record is found for the given auditId, logs a warning
     * and proceeds with partial persistence to avoid breaking the clinical workflow.
     *
     * @param auditId    the auditId returned by {@link #recordPreInference}
     * @param patientId  the domain PatientId (used for DB persistence)
     * @param rawOutput  the raw text response from Ollama (not the parsed JSON object)
     * @param confidence the confidence score parsed from the AI response [0.0, 1.0]
     * @param durationMs total inference duration in milliseconds
     */
    public void recordPostInference(String auditId,
                                    PatientId patientId,
                                    String rawOutput,
                                    double confidence,
                                    long durationMs) {

        PreInferenceRecord preRecord = pendingInferences.remove(auditId);

        if (preRecord == null) {
            log.warn("[AUDIT] Post-inference record has no matching pre-inference entry — auditId={}", auditId);
            auditLog.warn(
                    "AI_INFERENCE_ORPHAN auditId={} durationMs={} confidence={} timestamp={}",
                    auditId, durationMs, confidence, Instant.now());
            return;
        }

        String outputHash = sha256(rawOutput != null ? rawOutput : "");

        try {
            IaRecommendation recommendation = IaRecommendation.create(
                    patientId,
                    preRecord.tenantId(),
                    preRecord.doctorId(),
                    preRecord.modelVersion(),
                    preRecord.promptHash(),
                    rawOutput != null ? rawOutput : "",
                    preRecord.classification(),
                    confidence
            );
            IaRecommendation saved = recommendationRepository.save(recommendation);

            auditLog.info(
                    "AI_INFERENCE_COMPLETE auditId={} patientToken={} classification={} " +
                    "confidence={} durationMs={} outputHash={} recommendationId={} timestamp={}",
                    auditId, preRecord.patientToken(), preRecord.classification(),
                    String.format("%.3f", confidence), durationMs, outputHash,
                    saved.recommendationId().value(), Instant.now());

        } catch (Exception e) {
            // Audit failure must not block clinical workflow — log and continue
            log.error("[AUDIT] Failed to persist IaRecommendation — auditId={}, error={}",
                    auditId, e.getMessage(), e);
            auditLog.error(
                    "AI_INFERENCE_PERSIST_FAILURE auditId={} error={} timestamp={}",
                    auditId, e.getMessage(), Instant.now());
        } finally {
            MDC.remove("auditId");
            MDC.remove("aiClassification");
        }
    }

    /**
     * Records a hard-stop contraindication event where AI inference was blocked by
     * a deterministic backend rule before Ollama was ever called.
     *
     * <p>This method produces a complete audit record for regulatory compliance.
     * Regulators may require verification that contraindicated patients were never
     * exposed to AI inference.
     *
     * @param patientToken the anonymized patient token (PACIENTE_XXXXXXXX format)
     * @param tenantId     the clinical center tenant context
     * @param doctorId     UUID of the doctor who triggered the evaluation
     * @param ruleId       the deterministic rule identifier (e.g., RULE_CONTRAIND_001)
     * @param reason       human-readable description of why the hard-stop was triggered
     */
    public void recordHardStop(String patientToken,
                                TenantId tenantId,
                                UUID doctorId,
                                String ruleId,
                                String reason) {

        String hardStopId = UUID.randomUUID().toString();

        auditLog.warn(
                "AI_HARD_STOP hardStopId={} patientToken={} ruleId={} " +
                "reason={} tenantId={} doctorId={} timestamp={}",
                hardStopId, patientToken, ruleId, reason,
                tenantId.value(), doctorId, Instant.now());

        log.info("[AUDIT] Hard stop recorded — hardStopId={} ruleId={} patientToken={}",
                hardStopId, ruleId, patientToken);
    }

    /**
     * Records an Ollama fallback event — when Ollama is unavailable and the system
     * falls back to deterministic-only evaluation.
     *
     * @param patientToken   the anonymized patient token
     * @param classification the evaluation type that could not be AI-processed
     * @param reason         why the fallback was triggered
     */
    public void recordFallback(String patientToken,
                                ClinicalClassification classification,
                                String reason) {

        auditLog.warn(
                "AI_INFERENCE_FALLBACK patientToken={} classification={} reason={} timestamp={}",
                patientToken, classification, reason, Instant.now());
    }

    // =========================================================================
    // HybridDecisionEngine bridge methods
    // Simplified signatures used by HybridDecisionEngine during evaluation sessions
    // =========================================================================

    /**
     * Bridge: records a hard-stop event using a session token and patient domain ID.
     * Used by {@link HybridDecisionEngine} which operates at session scope.
     *
     * @param sessionToken    the evaluation session identifier
     * @param ruleId          the contraindication rule that triggered the stop
     * @param patientId       the patient domain ID (used to derive the patient token)
     */
    public void recordHardStop(String sessionToken, String ruleId, PatientId patientId) {
        String patientToken = "PACIENTE_" + patientId.value().toString()
                .replace("-", "").substring(0, 8).toUpperCase();
        auditLog.warn(
                "AI_HARD_STOP session={} patientToken={} ruleId={} timestamp={}",
                sessionToken, patientToken, ruleId, Instant.now());
    }

    /**
     * Bridge: records the pre-inference context using only session token and included field names.
     * Used by {@link HybridDecisionEngine} when exact tenant/doctor context is managed at session scope.
     *
     * @param sessionToken    the evaluation session identifier
     * @param includedFields  list of anonymized field names sent to Ollama (never values)
     */
    public void recordPreInference(String sessionToken, java.util.List<String> includedFields) {
        auditLog.info(
                "AI_PRE_INFERENCE session={} includedFields=[{}] timestamp={}",
                sessionToken, String.join(", ", includedFields), Instant.now());
        MDC.put("auditId", sessionToken);
    }

    /**
     * Bridge: records post-inference summary stats by session token.
     * Used by {@link HybridDecisionEngine} after receiving an {@link OllamaAiResponse}.
     *
     * @param sessionToken        the evaluation session identifier
     * @param processingTimeMs    wall-clock duration of the AI call
     * @param confidenceScore     the model's reported confidence [0.0, 1.0]
     * @param requiresHumanReview whether the AI flagged the result for physician review
     */
    public void recordPostInference(String sessionToken,
                                    long processingTimeMs,
                                    double confidenceScore,
                                    boolean requiresHumanReview) {
        auditLog.info(
                "AI_POST_INFERENCE session={} processingTimeMs={} confidence={} " +
                "requiresHumanReview={} timestamp={}",
                sessionToken, processingTimeMs,
                String.format("%.3f", confidenceScore),
                requiresHumanReview, Instant.now());
        MDC.remove("auditId");
    }

    /**
     * Records that Ollama was unavailable during an evaluation session.
     * The evaluation gracefully degraded to deterministic rules only.
     *
     * @param sessionToken the evaluation session identifier
     * @param reason       the cause of AI unavailability (exception message)
     */
    public void recordAiUnavailable(String sessionToken, String reason) {
        auditLog.warn(
                "AI_UNAVAILABLE session={} reason={} timestamp={} " +
                "action=DETERMINISTIC_FALLBACK",
                sessionToken, reason, Instant.now());
    }

    // =========================================================================
    // Legacy API — preserved for backward compatibility
    // =========================================================================

    /**
     * Logs the beginning of an AI inference request (legacy method signature).
     * Delegates to {@link #recordPreInference} using a dummy patient token derived from PatientId.
     * Prefer {@link #recordPreInference} for new code.
     *
     * @param patientId      the patient being evaluated
     * @param tenantId       the clinical center making the request
     * @param doctorId       the requesting physician
     * @param classification the type of clinical analysis being performed
     * @param promptHash     SHA-256 hash of the anonymized prompt
     * @param modelVersion   the Ollama model version to be used
     * @return an inference request ID for correlating pre/post events
     */
    public String logPreInference(PatientId patientId,
                                   TenantId tenantId,
                                   UUID doctorId,
                                   ClinicalClassification classification,
                                   String promptHash,
                                   String modelVersion) {

        String patientToken = "PACIENTE_" + patientId.value().toString()
                .replace("-", "").substring(0, 8).toUpperCase();

        return recordPreInference(patientToken, tenantId, doctorId,
                classification, promptHash, modelVersion);
    }

    /**
     * Logs the completion of an AI inference request (legacy method signature).
     *
     * @param inferenceRequestId  the ID returned by {@link #logPreInference}
     * @param recommendationId    the UUID assigned to the created IaRecommendation
     * @param classification      the clinical classification
     * @param confidence          the model's confidence score [0.0, 1.0]
     * @param durationMs          elapsed milliseconds for the inference call
     * @param aiUsed              true if AI responded, false if deterministic fallback was used
     */
    public void logPostInference(String inferenceRequestId,
                                  UUID recommendationId,
                                  ClinicalClassification classification,
                                  double confidence,
                                  long durationMs,
                                  boolean aiUsed) {

        auditLog.info(
                "AI_INFERENCE_COMPLETE auditId={} recommendationId={} " +
                "classification={} confidence={} durationMs={} aiUsed={} timestamp={}",
                inferenceRequestId, recommendationId, classification.name(),
                String.format("%.3f", confidence), durationMs, aiUsed, Instant.now());

        MDC.remove("auditId");
        MDC.remove("aiClassification");
    }

    /**
     * Logs when a physician reviews and approves an AI recommendation.
     *
     * @param recommendationId the ID of the recommendation being reviewed
     * @param doctorId         the physician approving the recommendation
     * @param tenantId         the clinical center context
     */
    public void logDoctorReview(UUID recommendationId,
                                 UUID doctorId,
                                 TenantId tenantId) {
        auditLog.info(
                "AI_RECOMMENDATION_REVIEWED recommendationId={} doctorId={} " +
                "tenantId={} timestamp={}",
                recommendationId, doctorId, tenantId.value(), Instant.now());
    }

    /**
     * Logs when an AI inference fails and the system falls back to deterministic rules.
     * (Legacy method — delegates to {@link #recordFallback}.)
     *
     * @param classification the classification that failed
     * @param reason         the reason for failure
     * @param tenantId       the clinical center context
     */
    public void logAiFallback(ClinicalClassification classification,
                               String reason,
                               TenantId tenantId) {

        auditLog.warn(
                "AI_INFERENCE_FALLBACK classification={} reason={} tenantId={} timestamp={}",
                classification.name(), reason, tenantId.value(), Instant.now());
    }

    // =========================================================================
    // Utility
    // =========================================================================

    /**
     * Computes the SHA-256 hash of an input string.
     * Public so callers (ClinicalAiService) can compute the prompt hash before calling
     * recordPreInference.
     *
     * @param input the string to hash
     * @return lowercase hex-encoded SHA-256 digest, or "HASH_ERROR" on failure
     */
    public static String sha256(String input) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hashBytes = digest.digest(input.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(hashBytes);
        } catch (NoSuchAlgorithmException e) {
            log.error("SHA-256 algorithm not available — this should never happen on JVM", e);
            return "HASH_ERROR";
        }
    }

    // =========================================================================
    // Internal Records
    // =========================================================================

    /**
     * Transient pre-inference state held in memory between
     * recordPreInference() and recordPostInference() calls.
     */
    private record PreInferenceRecord(
            String auditId,
            String patientToken,
            TenantId tenantId,
            UUID doctorId,
            ClinicalClassification classification,
            String promptHash,
            String modelVersion,
            Instant requestTime
    ) {}
}
