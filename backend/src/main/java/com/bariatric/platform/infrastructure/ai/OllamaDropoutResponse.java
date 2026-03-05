package com.bariatric.platform.infrastructure.ai;

import java.util.List;

/**
 * Response DTO for Ollama dropout risk prediction AI output.
 *
 * <p>Represents the structured AI analysis returned after evaluating a patient's
 * dropout risk using the Llama 3 model. This object is created by
 * {@link OllamaAdapter#predictDropoutRiskAsync} and consumed by
 * {@link RetentionStrategyEngine} to enrich retention strategies.
 *
 * // COMPLIANCE: This object contains only clinical behavior metrics — no PHI.
 *                The anonymization gate in PatientContextAnonymizer guarantees this.
 */
public class OllamaDropoutResponse {

    private final String riesgoAbandono;          // CRITICO | ALTO | MODERADO | BAJO
    private final double confidenceScore;          // 0.0 - 1.0
    private final String contextoInterpretativo;  // AI reasoning text
    private final boolean requiereIntervencionHumana;
    private final String tipoIntervencionSugerida;
    private final List<String> alertasAdicionales;
    private final EstrategiaRetencion estrategiaRetencion;
    private final long processingTimeMs;

    private OllamaDropoutResponse(Builder b) {
        this.riesgoAbandono            = b.riesgoAbandono;
        this.confidenceScore           = b.confidenceScore;
        this.contextoInterpretativo    = b.contextoInterpretativo;
        this.requiereIntervencionHumana = b.requiereIntervencionHumana;
        this.tipoIntervencionSugerida  = b.tipoIntervencionSugerida;
        this.alertasAdicionales        = b.alertasAdicionales;
        this.estrategiaRetencion       = b.estrategiaRetencion;
        this.processingTimeMs          = b.processingTimeMs;
    }

    public String getRiesgoAbandono()                    { return riesgoAbandono; }
    public double getConfidenceScore()                   { return confidenceScore; }
    public String getContextoInterpretativo()            { return contextoInterpretativo; }
    public boolean isRequiereIntervencionHumana()        { return requiereIntervencionHumana; }
    public String getTipoIntervencionSugerida()          { return tipoIntervencionSugerida; }
    public List<String> getAlertasAdicionales()          { return alertasAdicionales; }
    public EstrategiaRetencion getEstrategiaRetencion()  { return estrategiaRetencion; }
    public long getProcessingTimeMs()                    { return processingTimeMs; }

    public static Builder builder() { return new Builder(); }

    /**
     * Creates a fallback response when AI is unavailable.
     */
    public static OllamaDropoutResponse fallback(String reason, long processingTimeMs) {
        return builder()
                .riesgoAbandono("BAJO")
                .confidenceScore(0.0)
                .contextoInterpretativo("IA no disponible: " + reason)
                .requiereIntervencionHumana(false)
                .tipoIntervencionSugerida(null)
                .alertasAdicionales(List.of())
                .estrategiaRetencion(null)
                .processingTimeMs(processingTimeMs)
                .build();
    }

    public static class Builder {
        private String riesgoAbandono;
        private double confidenceScore;
        private String contextoInterpretativo;
        private boolean requiereIntervencionHumana;
        private String tipoIntervencionSugerida;
        private List<String> alertasAdicionales = List.of();
        private EstrategiaRetencion estrategiaRetencion;
        private long processingTimeMs;

        public Builder riesgoAbandono(String v)                      { this.riesgoAbandono = v; return this; }
        public Builder confidenceScore(double v)                     { this.confidenceScore = v; return this; }
        public Builder contextoInterpretativo(String v)              { this.contextoInterpretativo = v; return this; }
        public Builder requiereIntervencionHumana(boolean v)         { this.requiereIntervencionHumana = v; return this; }
        public Builder tipoIntervencionSugerida(String v)            { this.tipoIntervencionSugerida = v; return this; }
        public Builder alertasAdicionales(List<String> v)            { this.alertasAdicionales = v; return this; }
        public Builder estrategiaRetencion(EstrategiaRetencion v)    { this.estrategiaRetencion = v; return this; }
        public Builder processingTimeMs(long v)                      { this.processingTimeMs = v; return this; }

        public OllamaDropoutResponse build() { return new OllamaDropoutResponse(this); }
    }

    // =========================================================================
    // Nested data types
    // =========================================================================

    /**
     * AI-generated retention strategy with motivational message and action lists.
     */
    public static class EstrategiaRetencion {

        private final String mensajeMotivacional;
        private final List<AccionRetencion> accionesInmediatas;
        private final List<AccionRetencion> accionesCortoPlazo;

        public EstrategiaRetencion(String mensajeMotivacional,
                                    List<AccionRetencion> accionesInmediatas,
                                    List<AccionRetencion> accionesCortoPlazo) {
            this.mensajeMotivacional = mensajeMotivacional;
            this.accionesInmediatas  = accionesInmediatas != null ? accionesInmediatas : List.of();
            this.accionesCortoPlazo  = accionesCortoPlazo != null ? accionesCortoPlazo : List.of();
        }

        public String getMensajeMotivacional()              { return mensajeMotivacional; }
        public List<AccionRetencion> getAccionesInmediatas() { return accionesInmediatas; }
        public List<AccionRetencion> getAccionesCortoPlazo() { return accionesCortoPlazo; }
    }

    /**
     * Individual retention action suggested by the AI.
     */
    public static class AccionRetencion {

        private final String accion;
        private final String responsable;
        private final String plazo;

        public AccionRetencion(String accion, String responsable, String plazo) {
            this.accion      = accion;
            this.responsable = responsable;
            this.plazo       = plazo;
        }

        public String getAccion()      { return accion; }
        public String getResponsable() { return responsable; }
        public String getPlazo()       { return plazo; }
    }
}
