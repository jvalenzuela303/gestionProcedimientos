package com.bariatric.platform.infrastructure.ai;

import com.bariatric.platform.domain.model.patient.Comorbidity;
import com.bariatric.platform.domain.model.patient.Patient;
import com.bariatric.platform.domain.model.surgery.Surgery;
import com.bariatric.platform.domain.model.surgery.SurgeryType;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Instant;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.regex.Pattern;
import java.util.stream.Collectors;

/**
 * Anonymizes patient domain objects into safe, PII-free context objects for Ollama prompts.
 *
 * <p>This component is the MANDATORY first step before any data reaches OllamaService.
 * The {@code anonymizationVerified} flag in the output context is set to {@code true}
 * only by this class — never by any other component. The ClinicalAiService must reject
 * any context where this flag is not {@code true}.
 *
 * <p>Anonymization transformations applied:
 * <ul>
 *   <li>Patient ID → PACIENTE_{8 chars UUID uppercase} token</li>
 *   <li>Absolute dates → relative time offsets (HACE_N_DIAS / SEMANAS / MESES / ANIOS)</li>
 *   <li>Distances → categorical ranges (MENOS_10KM / 10_30KM / 30_60KM / 60_100KM / MAS_100KM)</li>
 *   <li>PII patterns in free text → [DATO_ANONIMIZADO] via regex scrubbing</li>
 *   <li>Tenant ID, Doctor ID, DNI/HC → stripped entirely, never included in output</li>
 * </ul>
 *
 * <p>Audit logging policy: only the NAMES of included fields are logged — never their values.
 * This ensures audit trails can confirm what data was sent without retaining PHI.
 *
 * <p>Preserved from original implementation:
 * <ul>
 *   <li>CURP_PATTERN for Mexican CURP identifier scrubbing</li>
 *   <li>DR_NAME_PATTERN for doctor name masking in notes</li>
 *   <li>ISO_DATE_PATTERN and replaceIsoDatesWithOffsets for inline date conversion</li>
 *   <li>normalizeDistances for inline km mention conversion</li>
 * </ul>
 *
 * // SECURITY: This class is the PHI firewall. Any change to anonymization logic must
 *              be reviewed by the security/compliance team and regression-tested with the
 *              PII detection test suite before merging.
 * // COMPLIANCE: GDPR Art. 4(5) — pseudonymisation; HIPAA §164.514(b) — de-identification.
 */
@Component
public class PatientContextAnonymizer {

    private static final Logger log = LoggerFactory.getLogger(PatientContextAnonymizer.class);

    // =========================================================================
    // PII Regex Patterns
    // =========================================================================

    /** Mexican CURP: 18-character alphanumeric pattern */
    private static final Pattern CURP_PATTERN =
            Pattern.compile("\\b[A-Z]{4}\\d{6}[HM][A-Z]{5}[A-Z0-9]\\d\\b");

    /** Chilean/Argentine DNI or RUT with optional verification digit */
    private static final Pattern PATTERN_DNI_RUT =
            Pattern.compile("\\b\\d{7,8}[\\s-]?[A-Za-z0-9]?\\b");

    /** Email addresses */
    private static final Pattern EMAIL_PATTERN =
            Pattern.compile("[a-zA-Z0-9._%+\\-]+@[a-zA-Z0-9.\\-]+\\.[a-zA-Z]{2,}");

    /** Latin American phone numbers — Chilean, Mexican, Argentine formats */
    private static final Pattern PHONE_PATTERN =
            Pattern.compile("\\b(?:\\+?56|\\+?52|\\+?54)?[\\s-]?[2-9]\\d{7,8}\\b");

    /** Common name patterns: "Dr./Dra. Apellido Nombre" */
    private static final Pattern DR_NAME_PATTERN =
            Pattern.compile("\\b(?:Dr\\.?|Dra\\.?)\\s+[A-ZÁÉÍÓÚÑ][a-záéíóúñ]+(?:\\s+[A-ZÁÉÍÓÚÑ][a-záéíóúñ]+)*");

    /** Patient name hints in clinical notes: "paciente Juan", "sra. Maria" */
    private static final Pattern PATTERN_FULL_NAME_HINT =
            Pattern.compile("(?i)(paciente|sr\\.?|sra\\.?|don|doña)\\s+[A-ZÁÉÍÓÚÑ][a-záéíóúñ]+(?:\\s+[A-ZÁÉÍÓÚÑ][a-záéíóúñ]+)*");

    /** Historia clínica number patterns */
    private static final Pattern PATTERN_HC_NUMBER =
            Pattern.compile("(?i)(HC|HCL|historia\\s+cl[ií]nica|ficha)\\s*[:#]?\\s*\\d+");

    /** ISO date patterns: YYYY-MM-DD */
    private static final Pattern ISO_DATE_PATTERN =
            Pattern.compile("\\b(\\d{4})-(\\d{2})-(\\d{2})\\b");

    // =========================================================================
    // Distance Range Boundaries
    // =========================================================================

    private static final int DIST_NEAR      = 10;
    private static final int DIST_MEDIUM    = 30;
    private static final int DIST_FAR       = 60;
    private static final int DIST_VERY_FAR  = 100;

    private static final int SHORT_ID_LENGTH = 8;

    // =========================================================================
    // Public API — Structured Context Builders
    // =========================================================================

    /**
     * Anonymizes a Patient domain object into an {@link AnonymizedPatientContext} safe
     * for inclusion in an Ollama prompt for surgical candidacy evaluation.
     *
     * @param patient              the Patient domain aggregate
     * @param firstConsultDate     the date of first consultation (for relative offset)
     * @param distanceKm           patient distance to clinical center in kilometers
     * @param attemptsCount        number of prior weight loss attempts
     * @param completedStudies     list of completed clinical study identifiers
     * @param clinicalNotes        free-text clinical notes (will be PII-scrubbed)
     * @param ageYears             patient age in years (retrieved separately from vault)
     * @param sex                  patient sex token (retrieved separately from vault)
     * @return anonymized context with anonymizationVerified = true
     */
    public AnonymizedPatientContext anonymizeForCandidacy(
            Patient patient,
            Instant firstConsultDate,
            int distanceKm,
            int attemptsCount,
            List<String> completedStudies,
            String clinicalNotes,
            Integer ageYears,
            String sex) {

        String patientToken = buildPatientToken(patient.id().value().toString());
        List<String> includedFields = new ArrayList<>();

        // Anthropometric data — numeric, not individually identifying
        BigDecimal bmi = patient.anthropometric().bmi();
        BigDecimal weightKg = patient.anthropometric().weightKg();
        BigDecimal heightCm = patient.anthropometric().heightCm();
        includedFields.add("imc_actual");
        includedFields.add("peso_kg");
        includedFields.add("talla_cm");

        // Age — single numeric, not identifying in clinical context
        if (ageYears != null) includedFields.add("edad_anios");

        // Sex — categorical
        if (sex != null) includedFields.add("sexo");

        // Comorbidities — enum names, not free text
        List<String> comorbidities = patient.comorbidities().stream()
                .map(Comorbidity::name)
                .collect(Collectors.toList());
        includedFields.add("comorbilidades_activas");

        // First consult date → relative offset
        String firstConsultOffset = toRelativeOffset(firstConsultDate);
        includedFields.add("primera_consulta_offset");

        includedFields.add("intentos_previos_baja_peso");
        includedFields.add("estudios_completados");

        // Distance → categorical range
        String distanceRange = toDistanceRange(distanceKm);
        includedFields.add("distancia_centro");

        includedFields.add("nivel_adherencia_observado");

        // Previous treatments — coded treatment names (non-PHI: clinical category labels)
        List<String> previousTreatments = patient.previousTreatments();
        if (!previousTreatments.isEmpty()) includedFields.add("tratamientos_previos");

        // Clinical notes — PII scrubbed
        String scrubbedNotes = scrubPii(clinicalNotes);
        includedFields.add("notas_clinicas_relevantes");

        // COMPLIANCE: Audit log records field names only — never values
        log.info("[ANONYMIZER] Candidacy context built — token={}, fields=[{}]",
                patientToken, String.join(", ", includedFields));

        return new AnonymizedPatientContext(
                patientToken,
                bmi,
                weightKg,
                heightCm,
                ageYears,
                sex,
                Collections.unmodifiableList(comorbidities),
                firstConsultOffset,
                attemptsCount,
                completedStudies != null ? List.copyOf(completedStudies) : List.of(),
                distanceRange,
                "MEDIA",        // Default — actual adherence level requires separate retrieval
                scrubbedNotes,
                List.copyOf(previousTreatments),
                true            // anonymizationVerified = true ONLY set here
        );
    }

    /**
     * Anonymizes patient and post-operative data into an {@link AnonymizedPostOpContext}
     * safe for inclusion in an Ollama prompt for postoperative risk detection.
     *
     * @param patient                    the Patient domain aggregate
     * @param surgery                    the Surgery aggregate (type, date)
     * @param currentWeight              current weight in kg at this follow-up control
     * @param preOpWeight                weight at time of surgery in kg
     * @param symptoms                   reported symptoms from the patient check-in
     * @param labValues                  laboratory values (key = test name, value = numeric)
     * @param lastControlDate            date of the last medical control
     * @param appointmentCompliancePct   percentage of scheduled appointments attended (0-100)
     * @param daysWithoutApp             days since patient last opened the mobile app
     * @param absencePattern             observed appointment absence pattern
     * @param weightTrend                observed recent weight trend
     * @param clinicalNotes              free-text clinical notes (PII-scrubbed)
     * @return anonymized post-op context with anonymizationVerified = true
     */
    public AnonymizedPostOpContext anonymizeForPostOp(
            Patient patient,
            Surgery surgery,
            BigDecimal currentWeight,
            BigDecimal preOpWeight,
            List<String> symptoms,
            Map<String, BigDecimal> labValues,
            Instant lastControlDate,
            double appointmentCompliancePct,
            int daysWithoutApp,
            String absencePattern,
            String weightTrend,
            String clinicalNotes) {

        String patientToken = buildPatientToken(patient.id().value().toString());
        List<String> includedFields = new ArrayList<>();

        // Surgery data — type and days elapsed (no absolute dates)
        SurgeryType surgeryType = surgery.surgeryType();
        long daysSinceSurgery = surgery.scheduledAt() != null
                ? ChronoUnit.DAYS.between(surgery.scheduledAt(), Instant.now()) : 0;
        String milestoneHito = classifyMilestone(daysSinceSurgery);
        includedFields.add("tipo_cirugia");
        includedFields.add("dias_desde_cirugia");
        includedFields.add("hito_actual");

        // Weight and BMI calculations
        BigDecimal heightCm = patient.anthropometric().heightCm();
        BigDecimal imc = computeBmi(currentWeight, heightCm);
        BigDecimal imcPreop = computeBmi(preOpWeight, heightCm);
        double pepp = computePepp(preOpWeight, currentWeight, heightCm);
        includedFields.add("peso_inicial_kg");
        includedFields.add("peso_actual_kg");
        includedFields.add("talla_cm");
        includedFields.add("imc_actual");
        includedFields.add("imc_preoperatorio");
        includedFields.add("porcentaje_perdida_exceso_peso");

        includedFields.add("sintomas_reportados");
        includedFields.add("laboratorio");

        // Last control → days elapsed integer (not absolute date)
        long daysLastControl = lastControlDate != null
                ? ChronoUnit.DAYS.between(lastControlDate, Instant.now()) : -1;
        includedFields.add("dias_ultimo_control");

        includedFields.add("porcentaje_cumplimiento_citas");
        includedFields.add("dias_sin_abrir_app");
        includedFields.add("patron_inasistencia");
        includedFields.add("tendencia_peso_ultimas_semanas");

        // Clinical notes — PII scrubbed
        String scrubbedNotes = scrubPii(clinicalNotes);
        includedFields.add("notas_clinicas_relevantes");

        // COMPLIANCE: Audit log records field names only — never values
        log.info("[ANONYMIZER] PostOp context built — token={}, fields=[{}]",
                patientToken, String.join(", ", includedFields));

        return new AnonymizedPostOpContext(
                patientToken,
                surgeryType.name(),
                (int) daysSinceSurgery,
                milestoneHito,
                preOpWeight,
                currentWeight,
                heightCm,
                imc,
                imcPreop,
                pepp,
                symptoms != null ? List.copyOf(symptoms) : List.of(),
                labValues != null ? Collections.unmodifiableMap(labValues) : Collections.emptyMap(),
                (int) daysLastControl,
                appointmentCompliancePct,
                daysWithoutApp,
                absencePattern,
                weightTrend,
                scrubbedNotes,
                true            // anonymizationVerified = true ONLY set here
        );
    }

    /**
     * Simplified anonymization entry point used by {@link HybridDecisionEngine}.
     *
     * <p>Builds a candidacy context using available patient data with safe defaults for
     * fields that require external retrieval (distance, age, notes). This overload is
     * provided so the engine does not need to coordinate the full parameter set when
     * only clinical metrics are required for contraindication checking.
     *
     * @param patient      the Patient domain aggregate
     * @param sessionToken the evaluation session token (used to derive the patient code)
     * @return an anonymized candidacy context, anonymizationVerified = true
     */
    public AnonymizedPatientContext anonymize(Patient patient, String sessionToken) {
        return anonymizeForCandidacy(
                patient,
                Instant.now().minus(90, ChronoUnit.DAYS), // default first consult offset
                30,                                        // default distance: 10_30KM range
                patient.previousTreatments().size(),       // prior weight loss attempts from treatments
                List.of(),                                 // completed studies: unknown at this point
                null,                                      // clinical notes: none
                null,                                      // age: not required for hybrid engine
                null                                       // sex: not required for hybrid engine
        );
    }

    /**
     * Anonymizes {@link DropoutRiskPredictor.PatientAdherenceMetrics} into an
     * {@link AnonymizedPatientContext} safe for inclusion in Ollama dropout-risk prompts.
     *
     * <p>The patient token inside {@code metrics} is already opaque (PACIENTE_XXXXXXXX).
     * Coordinator notes are PII-scrubbed. BMI / weight fields are null since adherence
     * metrics don't carry anthropometric data.
     *
     * @param metrics       the patient's adherence metrics (token is already anonymized)
     * @param scoringResult the deterministic scoring result (not embedded, used for audit)
     * @param sessionToken  the evaluation session token for audit correlation
     * @return anonymized context with anonymizationVerified = true
     */
    public AnonymizedPatientContext anonymizeAdherenceMetrics(
            DropoutRiskPredictor.PatientAdherenceMetrics metrics,
            DropoutRiskPredictor.ScoringResult scoringResult,
            String sessionToken) {

        List<String> includedFields = new ArrayList<>();
        includedFields.add("patron_inasistencia");
        includedFields.add("tendencia_peso");
        includedFields.add("porcentaje_cumplimiento");
        includedFields.add("dias_sin_control");
        includedFields.add("dias_sin_app");
        includedFields.add("estado_psicologico");
        includedFields.add("soporte_social");
        includedFields.add("mes_postoperatorio");
        includedFields.add("comorbilidades_activas");
        if (metrics.getNotasCoordinador() != null && !metrics.getNotasCoordinador().isBlank()) {
            includedFields.add("notas_coordinador");
        }

        // COMPLIANCE: Audit log records field names only — never values
        log.info("[ANONYMIZER] Adherence context built for dropout — token={}, session={}, fields=[{}]",
                metrics.getPatientToken(), sessionToken, String.join(", ", includedFields));

        String scrubbedNotes = scrubPii(metrics.getNotasCoordinador());

        // Map adherence data into AnonymizedPatientContext (no anthropometric data available)
        // primeraConsultaOffset repurposed as "mes_postoperatorio" indicator
        String mesPostopStr = "MES_POSTOP_" + metrics.getMesPostoperatorio();

        return new AnonymizedPatientContext(
                metrics.getPatientToken(),            // already tokenized by DropoutRiskPredictor
                null,                                 // imcActual: not available in adherence context
                null,                                 // pesoKg: not available
                null,                                 // tallaCm: not available
                null,                                 // edadAnios: not available
                null,                                 // sexo: not available
                metrics.getComorbilidadesActivas() != null
                        ? Collections.unmodifiableList(metrics.getComorbilidadesActivas()) : List.of(),
                mesPostopStr,                         // primeraConsultaOffset → mes postop indicator
                0,                                    // intentosPreviosBajaPeso: N/A for dropout
                List.of(),                            // estudiosCompletados: N/A for dropout
                metrics.getDistanciaCentro() != null
                        ? metrics.getDistanciaCentro() : "DESCONOCIDA",
                buildAdherenceLevel(metrics),         // nivelAdherenciaObservado
                scrubbedNotes,                        // notasClinicasRelevantes (PII scrubbed)
                List.of(),                            // tratamientosPrevios: N/A for dropout context
                true                                  // anonymizationVerified ONLY set here
        );
    }

    /** Maps appointment compliance percentage to a categorical adherence level. */
    private String buildAdherenceLevel(DropoutRiskPredictor.PatientAdherenceMetrics m) {
        double pct = m.getPorcentajeCumplimiento();
        if (pct >= 85.0) return "ALTA";
        if (pct >= 60.0) return "MEDIA";
        if (pct >= 40.0) return "BAJA";
        return "MUY_BAJA";
    }

    // =========================================================================
    // Legacy String-based API (preserved for backward compatibility)
    // =========================================================================

    /**
     * Anonymizes a raw clinical context string by applying all PII scrubbing patterns.
     * This method is preserved from the original implementation for backward compatibility.
     * Prefer the structured {@code anonymizeForCandidacy} and {@code anonymizeForPostOp}
     * methods for new integrations.
     *
     * @param rawContext    the clinical context string potentially containing PHI
     * @param patientId     the patient's UUID, used to generate the opaque PACIENTE_ code
     * @param referenceDate the date from which relative offsets are calculated
     * @return the anonymized context string safe for AI processing
     */
    public String anonymize(String rawContext, UUID patientId, LocalDate referenceDate) {
        if (rawContext == null || rawContext.isBlank()) {
            return "";
        }

        String result = rawContext;

        // Step 1: Replace patient UUID with opaque short code
        String patientCode = "PACIENTE_" + patientId.toString()
                .replace("-", "")
                .substring(0, SHORT_ID_LENGTH)
                .toUpperCase();
        result = result.replace(patientId.toString(), patientCode);

        // Step 2: Convert ISO dates to relative offsets
        result = replaceIsoDatesWithOffsets(result, referenceDate);

        // Step 3: Remove structured PII via regex patterns
        result = EMAIL_PATTERN.matcher(result).replaceAll("[EMAIL_OMITIDO]");
        result = PHONE_PATTERN.matcher(result).replaceAll("[TELEFONO_OMITIDO]");
        result = CURP_PATTERN.matcher(result).replaceAll("[CURP_OMITIDO]");
        result = DR_NAME_PATTERN.matcher(result).replaceAll("[MEDICO_OMITIDO]");

        // Step 4: Normalize geographic distances to categorical ranges
        result = normalizeDistances(result);

        log.debug("[ANONYMIZER] String context anonymized — patientCode={}", patientCode);
        return result;
    }

    /**
     * Applies PII safety-net scrubbing to a pre-assembled structured prompt string.
     * Preserved from original implementation.
     *
     * @param contextBuilder pre-assembled anonymous context string
     * @return the same string with an additional regex safety pass applied
     */
    public String anonymizeStructured(String contextBuilder) {
        if (contextBuilder == null) return "";
        String result = EMAIL_PATTERN.matcher(contextBuilder).replaceAll("[EMAIL_OMITIDO]");
        result = PHONE_PATTERN.matcher(result).replaceAll("[TELEFONO_OMITIDO]");
        result = CURP_PATTERN.matcher(result).replaceAll("[CURP_OMITIDO]");
        result = DR_NAME_PATTERN.matcher(result).replaceAll("[MEDICO_OMITIDO]");
        return result;
    }

    // =========================================================================
    // Package-Visible Helpers (for unit testing)
    // =========================================================================

    /**
     * Converts an absolute Instant to a relative time offset string.
     * Format: HACE_N_DIAS | HACE_N_SEMANAS | HACE_N_MESES | HACE_N_ANIOS
     * Package-visible for unit testing.
     */
    String toRelativeOffset(Instant date) {
        if (date == null) return "FECHA_NO_DISPONIBLE";
        long days = Math.max(0, ChronoUnit.DAYS.between(date, Instant.now()));

        if (days < 14)        return "HACE_" + days + "_DIAS";
        if (days < 60)        return "HACE_" + (days / 7) + "_SEMANAS";
        if (days < 730)       return "HACE_" + (days / 30) + "_MESES";
        return "HACE_" + (days / 365) + "_ANIOS";
    }

    /**
     * Converts a distance in kilometers to a categorical range string.
     * Ranges: MENOS_10KM | 10_30KM | 30_60KM | 60_100KM | MAS_100KM
     * Package-visible for unit testing.
     */
    String toDistanceRange(int distanceKm) {
        if (distanceKm < DIST_NEAR)      return "MENOS_10KM";
        if (distanceKm < DIST_MEDIUM)    return "10_30KM";
        if (distanceKm < DIST_FAR)       return "30_60KM";
        if (distanceKm < DIST_VERY_FAR)  return "60_100KM";
        return "MAS_100KM";
    }

    /**
     * Scrubs PII patterns from a clinical notes free-text string.
     * Replaces matched PII with [DATO_ANONIMIZADO].
     * Package-visible for unit testing.
     */
    String scrubPii(String freeText) {
        if (freeText == null || freeText.isBlank()) return "";
        String s = freeText;
        s = CURP_PATTERN.matcher(s).replaceAll("[DATO_ANONIMIZADO]");
        s = PATTERN_DNI_RUT.matcher(s).replaceAll("[DATO_ANONIMIZADO]");
        s = EMAIL_PATTERN.matcher(s).replaceAll("[DATO_ANONIMIZADO]");
        s = PHONE_PATTERN.matcher(s).replaceAll("[DATO_ANONIMIZADO]");
        s = DR_NAME_PATTERN.matcher(s).replaceAll("[MEDICO_OMITIDO]");
        s = PATTERN_FULL_NAME_HINT.matcher(s).replaceAll("[PACIENTE]");
        s = PATTERN_HC_NUMBER.matcher(s).replaceAll("[DATO_ANONIMIZADO]");
        return s.trim();
    }

    // =========================================================================
    // Private Helpers
    // =========================================================================

    private String buildPatientToken(String patientIdUuid) {
        String hex = patientIdUuid.replace("-", "").toUpperCase();
        return "PACIENTE_" + hex.substring(0, SHORT_ID_LENGTH);
    }

    private String classifyMilestone(long daysSinceSurgery) {
        if (daysSinceSurgery <= 45)  return "MES_1";
        if (daysSinceSurgery <= 105) return "MES_3";
        if (daysSinceSurgery <= 240) return "MES_6";
        if (daysSinceSurgery <= 420) return "MES_12";
        return "FUERA_PROTOCOLO";
    }

    private BigDecimal computeBmi(BigDecimal weightKg, BigDecimal heightCm) {
        if (weightKg == null || heightCm == null || heightCm.compareTo(BigDecimal.ZERO) == 0) {
            return BigDecimal.ZERO;
        }
        BigDecimal heightMeters = heightCm.divide(new BigDecimal("100"), 6, RoundingMode.HALF_UP);
        BigDecimal heightSquared = heightMeters.multiply(heightMeters);
        return weightKg.divide(heightSquared, 2, RoundingMode.HALF_UP);
    }

    private double computePepp(BigDecimal preOpWeight, BigDecimal currentWeight, BigDecimal heightCm) {
        if (preOpWeight == null || currentWeight == null || heightCm == null) return 0.0;
        try {
            BigDecimal heightMeters = heightCm.divide(new BigDecimal("100"), 6, RoundingMode.HALF_UP);
            BigDecimal idealWeight = new BigDecimal("25").multiply(heightMeters).multiply(heightMeters);
            BigDecimal excessPreOp = preOpWeight.subtract(idealWeight);
            if (excessPreOp.compareTo(BigDecimal.ZERO) <= 0) return 0.0;
            BigDecimal weightLost = preOpWeight.subtract(currentWeight);
            return weightLost.divide(excessPreOp, 4, RoundingMode.HALF_UP)
                    .multiply(new BigDecimal("100")).doubleValue();
        } catch (Exception e) {
            return 0.0;
        }
    }

    /**
     * Replaces ISO date strings (YYYY-MM-DD) with relative time expressions.
     * Preserved from original implementation.
     */
    private String replaceIsoDatesWithOffsets(String text, LocalDate referenceDate) {
        return ISO_DATE_PATTERN.matcher(text).replaceAll(matchResult -> {
            try {
                LocalDate date = LocalDate.parse(matchResult.group());
                long daysBetween = Math.abs(ChronoUnit.DAYS.between(date, referenceDate));
                if (daysBetween < 7)        return "HACE_" + daysBetween + "_DIAS";
                if (daysBetween < 31)       return "HACE_" + (daysBetween / 7) + "_SEMANAS";
                if (daysBetween < 365)      return "HACE_" + (daysBetween / 30) + "_MESES";
                return "HACE_" + (daysBetween / 365) + "_ANIOS";
            } catch (Exception e) {
                return "[FECHA_OMITIDA]";
            }
        });
    }

    /**
     * Normalizes explicit km distance mentions in text to categorical ranges.
     * Preserved from original implementation, extended to cover the full 5-range schema.
     */
    private String normalizeDistances(String text) {
        return java.util.regex.Pattern.compile(
                "\\b(\\d+(?:\\.\\d+)?)\\s*(?:km|kilómetros?|kilometros?)\\b")
                .matcher(text)
                .replaceAll(matchResult -> {
                    try {
                        double km = Double.parseDouble(
                                matchResult.group().replaceAll("[^0-9.]", ""));
                        if (km < 10)  return "MENOS_10KM";
                        if (km < 30)  return "10_30KM";
                        if (km < 60)  return "30_60KM";
                        if (km < 100) return "60_100KM";
                        return "MAS_100KM";
                    } catch (NumberFormatException e) {
                        return "DISTANCIA_OMITIDA";
                    }
                });
    }

    // =========================================================================
    // Output Context Records
    // =========================================================================

    /**
     * Anonymized patient context for surgical candidacy evaluation prompts.
     * All fields are safe for inclusion in Ollama prompts.
     *
     * <p>The {@code anonymizationVerified} flag is the compliance gate.
     * Only this class sets it to {@code true}. Any component that receives this record
     * can trust that all anonymization transformations have been applied.
     */
    public record AnonymizedPatientContext(
            String patientToken,
            BigDecimal imcActual,
            BigDecimal pesoKg,
            BigDecimal tallaCm,
            Integer edadAnios,
            String sexo,
            List<String> comorbilidadesActivas,
            String primeraConsultaOffset,
            int intentosPreviosBajaPeso,
            List<String> estudiosCompletados,
            String distanciaCentro,
            String nivelAdherenciaObservado,
            String notasClinicasRelevantes,
            List<String> tratamientosPrevios,
            boolean anonymizationVerified
    ) {
        /**
         * Returns the names of all fields included in this context, for audit log purposes.
         * Field VALUES are never logged — only the field names confirm what data was processed.
         *
         * // COMPLIANCE: HIPAA §164.312(b) - Audit: confirms field inclusion without exposing PHI values
         */
        public List<String> getIncludedFieldNames() {
            List<String> fields = new ArrayList<>();
            fields.add("imc_actual");
            fields.add("peso_kg");
            fields.add("talla_cm");
            if (edadAnios != null)   fields.add("edad_anios");
            if (sexo != null)        fields.add("sexo");
            fields.add("comorbilidades_activas");
            fields.add("primera_consulta_offset");
            fields.add("intentos_previos_baja_peso");
            if (!estudiosCompletados.isEmpty()) fields.add("estudios_completados");
            fields.add("distancia_centro");
            fields.add("nivel_adherencia_observado");
            if (notasClinicasRelevantes != null && !notasClinicasRelevantes.isBlank()) {
                fields.add("notas_clinicas_relevantes");
            }
            if (tratamientosPrevios != null && !tratamientosPrevios.isEmpty()) {
                fields.add("tratamientos_previos");
            }
            return List.copyOf(fields);
        }
    }

    /**
     * Anonymized patient and surgery context for postoperative risk detection prompts.
     * All fields are safe for inclusion in Ollama prompts.
     */
    public record AnonymizedPostOpContext(
            String patientToken,
            String tipoCirugia,
            int diasDesdeCirugia,
            String hitoActual,
            BigDecimal pesoInicialKg,
            BigDecimal pesoActualKg,
            BigDecimal tallaCm,
            BigDecimal imcActual,
            BigDecimal imcPreoperatorio,
            double porcentajePerdidaExcesoPeso,
            List<String> sintomasReportados,
            Map<String, BigDecimal> laboratorio,
            int diasUltimoControl,
            double porcentajeCumplimientoCitas,
            int diasSinAbrirApp,
            String patronInasistencia,
            String tendenciaPesoUltimasSemanas,
            String notasClinicasRelevantes,
            boolean anonymizationVerified
    ) {}
}
