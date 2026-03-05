package com.bariatric.platform.infrastructure.ai;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;

/**
 * Motor de selección de estrategias de retención para pacientes en riesgo de abandono.
 *
 * Define cuatro planes de acción diferenciados según el nivel de riesgo calculado
 * por el motor determinístico. El contexto de IA puede enriquecer las acciones
 * específicas dentro del plan, pero el nivel del plan lo determina siempre
 * el score determinístico.
 *
 * Niveles y estrategias:
 *   BAJO    (0-30):  Recordatorios automáticos, refuerzo positivo en app
 *   MEDIO   (31-60): Contacto activo del coordinador, agenda próxima cita
 *   ALTO    (61-80): Derivación a psicólogo, llamada del médico tratante
 *   CRITICO (81-100): Intervención inmediata, alerta a equipo médico completo
 */
@Service
public class RetentionStrategyEngine {

    private static final Logger log = LoggerFactory.getLogger(RetentionStrategyEngine.class);

    /**
     * Selecciona y construye la estrategia de retención apropiada.
     *
     * @param score      Score determinístico de riesgo (0-100)
     * @param riskLevel  Nivel de riesgo ya resuelto (BAJO|MEDIO|ALTO|CRITICO)
     * @param aiContext  Respuesta de Ollama con contexto enriquecido (puede ser null si IA no disponible)
     * @return           RetentionStrategy con acciones inmediatas y de corto plazo
     */
    public RetentionStrategy selectStrategy(int score, String riskLevel, OllamaDropoutResponse aiContext) {
        log.debug("[RSE] Seleccionando estrategia. riskLevel={} score={} aiAvailable={}",
                riskLevel, score, aiContext != null);

        return switch (riskLevel) {
            case "BAJO"    -> buildBajoStrategy(score, aiContext);
            case "MEDIO"   -> buildMedioStrategy(score, aiContext);
            case "ALTO"    -> buildAltoStrategy(score, aiContext);
            case "CRITICO" -> buildCriticoStrategy(score, aiContext);
            default        -> buildMedioStrategy(score, aiContext); // Fail-safe conservador
        };
    }

    // -------------------------------------------------------------------------
    // PLAN BAJO (0-30): Intervención mínima, retención preventiva
    // -------------------------------------------------------------------------

    private RetentionStrategy buildBajoStrategy(int score, OllamaDropoutResponse aiContext) {
        List<RetentionAction> immediateActions = new ArrayList<>();
        List<RetentionAction> shortTermActions = new ArrayList<>();

        immediateActions.add(RetentionAction.of(
                "Enviar recordatorio personalizado de próximo control via push notification",
                "sistema_automatico",
                "48h"
        ));
        immediateActions.add(RetentionAction.of(
                "Mostrar mensaje de refuerzo positivo en apertura de la aplicación",
                "sistema_automatico",
                "24h"
        ));

        shortTermActions.add(RetentionAction.of(
                "Verificar que el próximo control esté agendado en los próximos 30 días",
                "coordinador",
                "1_semana"
        ));
        shortTermActions.add(RetentionAction.of(
                "Habilitar meta gamificada de baja dificultad para mantener engagement",
                "sistema_automatico",
                "1_semana"
        ));

        // Enriquecer con acciones específicas sugeridas por la IA si están disponibles
        if (aiContext != null && aiContext.getEstrategiaRetencion() != null) {
            enrichActionsFromAi(immediateActions, shortTermActions, aiContext.getEstrategiaRetencion());
        }

        String motivationalMessage = aiContext != null && aiContext.getEstrategiaRetencion() != null
                ? aiContext.getEstrategiaRetencion().getMensajeMotivacional()
                : "Vas por muy buen camino. Cada control que completás es un paso hacia tu mejor versión. " +
                  "El equipo está contento con tu progreso y queremos seguir acompañándote.";

        return RetentionStrategy.builder()
                .riskLevel("BAJO")
                .planDescription("Retención preventiva mediante recordatorios automatizados y refuerzo positivo. " +
                        "Sin intervención humana activa requerida en este momento.")
                .immediateActions(immediateActions)
                .shortTermActions(shortTermActions)
                .motivationalMessage(motivationalMessage)
                .primaryResponsible("sistema_automatico")
                .escalationCondition("Escalar a MEDIO si score supera 30 en próxima evaluación semanal " +
                        "o si el paciente no responde a recordatorios en 14 días consecutivos.")
                .requiresHumanContact(false)
                .maxResponseTimeHours(72)
                .build();
    }

    // -------------------------------------------------------------------------
    // PLAN MEDIO (31-60): Contacto activo del coordinador
    // -------------------------------------------------------------------------

    private RetentionStrategy buildMedioStrategy(int score, OllamaDropoutResponse aiContext) {
        List<RetentionAction> immediateActions = new ArrayList<>();
        List<RetentionAction> shortTermActions = new ArrayList<>();

        immediateActions.add(RetentionAction.of(
                "Coordinador debe contactar al paciente para identificar barreras de adherencia",
                "coordinador",
                "48h"
        ));
        immediateActions.add(RetentionAction.of(
                "Agendar control médico en los próximos 15 días si hay uno pendiente o vencido",
                "coordinador",
                "48h"
        ));
        immediateActions.add(RetentionAction.of(
                "Enviar mensaje de contacto personalizado via plataforma o WhatsApp institucional",
                "coordinador",
                "24h"
        ));

        shortTermActions.add(RetentionAction.of(
                "Evaluar si existen barreras logísticas (transporte, trabajo, distancia) y proponer soluciones",
                "coordinador",
                "1_semana"
        ));
        shortTermActions.add(RetentionAction.of(
                "Revisar plan de metas gamificadas y ajustar dificultad si fuera necesario",
                "coordinador",
                "1_semana"
        ));
        shortTermActions.add(RetentionAction.of(
                "Confirmar que el paciente tiene red de soporte activa para el proceso",
                "coordinador",
                "2_semanas"
        ));

        if (aiContext != null && aiContext.getEstrategiaRetencion() != null) {
            enrichActionsFromAi(immediateActions, shortTermActions, aiContext.getEstrategiaRetencion());
        }

        String motivationalMessage = aiContext != null && aiContext.getEstrategiaRetencion() != null
                ? aiContext.getEstrategiaRetencion().getMensajeMotivacional()
                : "Sabemos que el camino tiene momentos difíciles. Queremos que sepas que el equipo " +
                  "está aquí para ayudarte cuando lo necesités. Juntos encontramos la forma de seguir adelante.";

        return RetentionStrategy.builder()
                .riskLevel("MEDIO")
                .planDescription("Intervención activa del coordinador para identificar y resolver barreras " +
                        "de adherencia antes de que el riesgo escale.")
                .immediateActions(immediateActions)
                .shortTermActions(shortTermActions)
                .motivationalMessage(motivationalMessage)
                .primaryResponsible("coordinador")
                .escalationCondition("Escalar a ALTO si no hay respuesta del paciente en 7 días, " +
                        "o si el coordinador detecta señales de alteración psicológica o evento vital.")
                .requiresHumanContact(true)
                .maxResponseTimeHours(48)
                .build();
    }

    // -------------------------------------------------------------------------
    // PLAN ALTO (61-80): Derivación a psicólogo + llamada médica
    // -------------------------------------------------------------------------

    private RetentionStrategy buildAltoStrategy(int score, OllamaDropoutResponse aiContext) {
        List<RetentionAction> immediateActions = new ArrayList<>();
        List<RetentionAction> shortTermActions = new ArrayList<>();

        immediateActions.add(RetentionAction.of(
                "Médico tratante debe llamar personalmente al paciente en las próximas 24-48 horas",
                "medico",
                "24h"
        ));
        immediateActions.add(RetentionAction.of(
                "Agendar evaluación psicológica urgente (plazo máximo 7 días)",
                "coordinador",
                "24h"
        ));
        immediateActions.add(RetentionAction.of(
                "Documentar en historia clínica el riesgo ALTO y las acciones tomadas",
                "coordinador",
                "24h"
        ));
        immediateActions.add(RetentionAction.of(
                "Notificar a todo el equipo multidisciplinario sobre el estado del paciente",
                "coordinador",
                "48h"
        ));

        shortTermActions.add(RetentionAction.of(
                "Realizar seguimiento semanal por psicólogo hasta estabilización del riesgo",
                "psicologo",
                "1_semana"
        ));
        shortTermActions.add(RetentionAction.of(
                "Revisar y ajustar plan de tratamiento con el equipo completo",
                "medico",
                "2_semanas"
        ));
        shortTermActions.add(RetentionAction.of(
                "Evaluar posibilidad de modalidad de control remoto (teleconsulta) si hay barreras logísticas",
                "coordinador",
                "1_semana"
        ));
        shortTermActions.add(RetentionAction.of(
                "Activar protocolo de contacto con familiar o red de apoyo si el paciente lo autoriza",
                "coordinador",
                "1_mes"
        ));

        if (aiContext != null && aiContext.getEstrategiaRetencion() != null) {
            enrichActionsFromAi(immediateActions, shortTermActions, aiContext.getEstrategiaRetencion());
        }

        String motivationalMessage = aiContext != null && aiContext.getEstrategiaRetencion() != null
                ? aiContext.getEstrategiaRetencion().getMensajeMotivacional()
                : "El camino que elegiste requiere valentía, y la tenés. Estamos preocupados por vos " +
                  "y queremos acompañarte en este momento. No tenés que pasar por esto solo. " +
                  "Hablemos juntos para encontrar la mejor manera de seguir.";

        return RetentionStrategy.builder()
                .riskLevel("ALTO")
                .planDescription("Intervención intensiva multidisciplinaria con foco en soporte psicológico " +
                        "y reenganche médico. Seguimiento semanal hasta reducir el riesgo a MEDIO o BAJO.")
                .immediateActions(immediateActions)
                .shortTermActions(shortTermActions)
                .motivationalMessage(motivationalMessage)
                .primaryResponsible("medico")
                .escalationCondition("Escalar a CRITICO si no hay respuesta en 48 horas, " +
                        "o si se detectan señales de crisis psicológica o de salud activa.")
                .requiresHumanContact(true)
                .maxResponseTimeHours(24)
                .build();
    }

    // -------------------------------------------------------------------------
    // PLAN CRITICO (81-100): Intervención inmediata — equipo completo
    // -------------------------------------------------------------------------

    private RetentionStrategy buildCriticoStrategy(int score, OllamaDropoutResponse aiContext) {
        List<RetentionAction> immediateActions = new ArrayList<>();
        List<RetentionAction> shortTermActions = new ArrayList<>();

        immediateActions.add(RetentionAction.of(
                "ALERTA INMEDIATA: notificar a médico jefe del programa bariátrico dentro de las próximas 2 horas",
                "medico",
                "24h"
        ));
        immediateActions.add(RetentionAction.of(
                "Médico tratante debe intentar contacto telefónico con el paciente en las próximas 24 horas",
                "medico",
                "24h"
        ));
        immediateActions.add(RetentionAction.of(
                "Psicólogo debe evaluar disponibilidad para atención de urgencia dentro de 24-48 horas",
                "psicologo",
                "24h"
        ));
        immediateActions.add(RetentionAction.of(
                "Activar alerta en sistema para revisión manual de historia clínica completa",
                "coordinador",
                "24h"
        ));
        immediateActions.add(RetentionAction.of(
                "Documentar todas las acciones tomadas con timestamp en la historia clínica del paciente",
                "coordinador",
                "24h"
        ));

        shortTermActions.add(RetentionAction.of(
                "Convocar reunión de equipo multidisciplinario para revisar el caso dentro de los 5 días hábiles",
                "medico",
                "1_semana"
        ));
        shortTermActions.add(RetentionAction.of(
                "Diseñar plan de seguimiento intensivo personalizado con responsables y fechas definidas",
                "coordinador",
                "1_semana"
        ));
        shortTermActions.add(RetentionAction.of(
                "Evaluar opciones de apoyo adicional: grupos de soporte, trabajo social, interconsulta psiquiátrica",
                "psicologo",
                "2_semanas"
        ));
        shortTermActions.add(RetentionAction.of(
                "Revisar si existen complicaciones médicas activas que contribuyan al riesgo y tratarlas",
                "medico",
                "1_semana"
        ));

        if (aiContext != null && aiContext.getEstrategiaRetencion() != null) {
            enrichActionsFromAi(immediateActions, shortTermActions, aiContext.getEstrategiaRetencion());
        }

        String motivationalMessage = aiContext != null && aiContext.getEstrategiaRetencion() != null
                ? aiContext.getEstrategiaRetencion().getMensajeMotivacional()
                : "Nos importás mucho y queremos que sepas que todo el equipo está pensando en vos. " +
                  "Hay momentos en que necesitamos apoyo extra, y para eso estamos. " +
                  "Por favor, respondé cuando te contactemos. Podemos encontrar el camino juntos.";

        return RetentionStrategy.builder()
                .riskLevel("CRITICO")
                .planDescription("INTERVENCIÓN INMEDIATA REQUERIDA. Activación del protocolo de crisis " +
                        "de abandono. Todo el equipo multidisciplinario debe ser notificado. " +
                        "Respuesta dentro de 24 horas es mandatoria.")
                .immediateActions(immediateActions)
                .shortTermActions(shortTermActions)
                .motivationalMessage(motivationalMessage)
                .primaryResponsible("medico")
                .escalationCondition("Si no se establece contacto con el paciente en 48 horas, " +
                        "considerar activación de protocolo de bienestar según regulación local.")
                .requiresHumanContact(true)
                .maxResponseTimeHours(24)
                .build();
    }

    // -------------------------------------------------------------------------
    // Enriquecimiento con acciones de IA
    // -------------------------------------------------------------------------

    /**
     * Agrega acciones sugeridas por la IA a las listas existentes,
     * evitando duplicados por descripción aproximada.
     * La IA enriquece pero no reemplaza las acciones base.
     */
    private void enrichActionsFromAi(
            List<RetentionAction> immediateActions,
            List<RetentionAction> shortTermActions,
            OllamaDropoutResponse.EstrategiaRetencion aiEstrategia) {

        if (aiEstrategia.getAccionesInmediatas() != null) {
            aiEstrategia.getAccionesInmediatas().forEach(aiAction -> {
                boolean alreadyPresent = immediateActions.stream()
                        .anyMatch(a -> a.accion().toLowerCase()
                                .contains(aiAction.getAccion().toLowerCase().substring(0, Math.min(20, aiAction.getAccion().length()))));
                if (!alreadyPresent) {
                    immediateActions.add(RetentionAction.of(
                            "[IA] " + aiAction.getAccion(),
                            aiAction.getResponsable(),
                            aiAction.getPlazo()
                    ));
                }
            });
        }

        if (aiEstrategia.getAccionesCortoPlazo() != null) {
            aiEstrategia.getAccionesCortoPlazo().forEach(aiAction -> {
                boolean alreadyPresent = shortTermActions.stream()
                        .anyMatch(a -> a.accion().toLowerCase()
                                .contains(aiAction.getAccion().toLowerCase().substring(0, Math.min(20, aiAction.getAccion().length()))));
                if (!alreadyPresent) {
                    shortTermActions.add(RetentionAction.of(
                            "[IA] " + aiAction.getAccion(),
                            aiAction.getResponsable(),
                            aiAction.getPlazo()
                    ));
                }
            });
        }
    }

    // =========================================================================
    // Clases de datos
    // =========================================================================

    /**
     * Estrategia de retención completa para un nivel de riesgo.
     */
    public static class RetentionStrategy {

        private final String riskLevel;
        private final String planDescription;
        private final List<RetentionAction> immediateActions;
        private final List<RetentionAction> shortTermActions;
        private final String motivationalMessage;
        private final String primaryResponsible;
        private final String escalationCondition;
        private final boolean requiresHumanContact;
        private final int maxResponseTimeHours;

        private RetentionStrategy(Builder b) {
            this.riskLevel            = b.riskLevel;
            this.planDescription      = b.planDescription;
            this.immediateActions     = b.immediateActions;
            this.shortTermActions     = b.shortTermActions;
            this.motivationalMessage  = b.motivationalMessage;
            this.primaryResponsible   = b.primaryResponsible;
            this.escalationCondition  = b.escalationCondition;
            this.requiresHumanContact = b.requiresHumanContact;
            this.maxResponseTimeHours = b.maxResponseTimeHours;
        }

        public String getRiskLevel()               { return riskLevel; }
        public String getPlanDescription()         { return planDescription; }
        public List<RetentionAction> getImmediateActions() { return immediateActions; }
        public List<RetentionAction> getShortTermActions() { return shortTermActions; }
        public String getMotivationalMessage()     { return motivationalMessage; }
        public String getPrimaryResponsible()      { return primaryResponsible; }
        public String getEscalationCondition()     { return escalationCondition; }
        public boolean isRequiresHumanContact()    { return requiresHumanContact; }
        public int getMaxResponseTimeHours()       { return maxResponseTimeHours; }

        public static Builder builder() { return new Builder(); }

        public static class Builder {
            private String riskLevel;
            private String planDescription;
            private List<RetentionAction> immediateActions;
            private List<RetentionAction> shortTermActions;
            private String motivationalMessage;
            private String primaryResponsible;
            private String escalationCondition;
            private boolean requiresHumanContact;
            private int maxResponseTimeHours;

            public Builder riskLevel(String v)                        { this.riskLevel = v; return this; }
            public Builder planDescription(String v)                  { this.planDescription = v; return this; }
            public Builder immediateActions(List<RetentionAction> v)  { this.immediateActions = v; return this; }
            public Builder shortTermActions(List<RetentionAction> v)  { this.shortTermActions = v; return this; }
            public Builder motivationalMessage(String v)              { this.motivationalMessage = v; return this; }
            public Builder primaryResponsible(String v)               { this.primaryResponsible = v; return this; }
            public Builder escalationCondition(String v)              { this.escalationCondition = v; return this; }
            public Builder requiresHumanContact(boolean v)            { this.requiresHumanContact = v; return this; }
            public Builder maxResponseTimeHours(int v)                { this.maxResponseTimeHours = v; return this; }

            public RetentionStrategy build() { return new RetentionStrategy(this); }
        }
    }

    /**
     * Acción individual dentro de un plan de retención.
     */
    public record RetentionAction(
            String accion,
            String responsable,
            String plazo) {

        public static RetentionAction of(String accion, String responsable, String plazo) {
            return new RetentionAction(accion, responsable, plazo);
        }
    }
}
