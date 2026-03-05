package com.bariatric.platform.application.dto.response;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * Response DTO for the AI-generated clinical summary use case.
 *
 * <p>Encapsulates a Llama 3–generated executive summary of a patient's current
 * clinical status, including achievements, active alerts, and next steps.
 *
 * <p>The summary is always supplementary to clinical judgment.
 * The {@code requiresHumanReview} flag is always {@code true} per GDPR Art. 22.
 *
 * // COMPLIANCE: GDPR Art. 22 — This response may not be used to make automated
 *                clinical decisions. A physician must review before clinical use.
 * // COMPLIANCE: HIPAA — Contains no PHI; only anonymized patient token and clinical metrics.
 */
public record ClinicalSummaryResponse(

        /** The patient's synthetic UUID identifier. */
        UUID patientId,

        /** The clinical center context for this summary. */
        UUID clinicalCenterId,

        /**
         * Executive summary paragraph synthesizing the patient's overall status.
         * Written in clear clinical language suitable for multidisciplinary review.
         */
        String resumenEjecutivo,

        /**
         * Current clinical phase label.
         * E.g., PRE_OPERATORIO, POST_OP_MES_1, POST_OP_MES_3, SEGUIMIENTO_LARGO_PLAZO.
         */
        String faseActual,

        /**
         * Key achievements since the patient enrolled in the bariatric program.
         * Phrased positively to reinforce adherence behavior.
         */
        List<String> logrosPrincipales,

        /**
         * Active clinical alerts flagged by the AI model.
         * Each alert is a brief statement suitable for physician review.
         */
        List<String> alertasActivas,

        /**
         * Immediate clinical recommendations derived from the patient's current status.
         * Ordered by urgency (most urgent first).
         */
        List<String> recomendacionesInmediatas,

        /**
         * Suggested next steps for the clinical team and patient over the coming weeks.
         */
        List<String> proximosPasos,

        /**
         * AI model confidence score for this summary (0.0–1.0).
         * Scores below 0.6 trigger mandatory human review escalation.
         */
        double confidenceScore,

        /**
         * Always {@code true}. The AI summary is supplementary context only —
         * it does not constitute a clinical decision.
         */
        boolean requiresHumanReview,

        /**
         * UUID of the persisted IaRecommendation record (for audit trail linkage).
         * Null if AI was unavailable (fallback summary returned).
         */
        UUID aiRecommendationId,

        /**
         * Whether the AI model was successfully invoked.
         * {@code false} indicates a deterministic fallback summary was returned.
         */
        boolean aiGenerated,

        /** Timestamp when this summary was generated. */
        Instant generatedAt

) {

    /**
     * Factory method for a fallback summary when Ollama is unavailable.
     *
     * @param patientId        the patient's UUID
     * @param clinicalCenterId the clinical center UUID
     * @param lifecycleStage   the patient's current lifecycle stage (for phase label)
     * @return a safe fallback response
     */
    public static ClinicalSummaryResponse fallback(UUID patientId,
                                                    UUID clinicalCenterId,
                                                    String lifecycleStage) {
        return new ClinicalSummaryResponse(
                patientId,
                clinicalCenterId,
                "Resumen generado con información clínica disponible. " +
                "El análisis de IA no estuvo disponible en este momento. " +
                "Revise manualmente el historial del paciente.",
                lifecycleStage,
                List.of(),
                List.of("El motor de IA no pudo generar alertas automáticas. Revisión manual requerida."),
                List.of("Revisar historial clínico manualmente.",
                        "Verificar adherencia al programa nutricional.",
                        "Confirmar próxima cita de control."),
                List.of("Agendar control de seguimiento según protocolo."),
                0.0,
                true,
                null,
                false,
                Instant.now()
        );
    }
}
