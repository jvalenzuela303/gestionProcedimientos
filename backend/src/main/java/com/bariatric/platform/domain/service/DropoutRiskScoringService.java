package com.bariatric.platform.domain.service;

import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/**
 * Domain service that computes a clinical dropout risk score for bariatric patients.
 *
 * <p>Dropout from the bariatric follow-up program is a primary driver of poor
 * long-term outcomes including weight regain, nutritional deficiencies, and
 * psychosocial deterioration. This scoring model quantifies risk on a 0-100 scale
 * using six validated risk factors and one protective factor drawn from the
 * program's longitudinal cohort analysis.
 *
 * <p>Score interpretation:
 * <ul>
 *   <li>0-29: LOW — standard follow-up protocol applies</li>
 *   <li>30-54: MODERATE — proactive outreach recommended within 2 weeks</li>
 *   <li>55-79: HIGH — urgent clinical team contact required within 72 hours</li>
 *   <li>80-100: CRITICAL — immediate intervention; escalate to surgeon</li>
 * </ul>
 *
 * <p>This is a pure domain service: it accepts a metrics value object and returns
 * a scoring result. It has no infrastructure dependencies, making it fully
 * unit-testable without mocks.
 */
@Service
public class DropoutRiskScoringService {

    /**
     * Input metrics required to compute the dropout risk score.
     * All fields are primitive to avoid null-handling in scoring logic.
     *
     * @param daysSinceLastCheckup          days elapsed since the patient's last clinical checkup
     * @param appointmentCompliancePercent  percentage of scheduled appointments attended (0-100)
     * @param hasSystematicAbsencePattern   true if the patient shows a pattern of consecutive misses
     * @param hasWeightRegain               true if the patient's weight has increased since nadir
     * @param daysSinceLastAppActivity      days since the patient last used the mobile app
     * @param hasEmotionalRiskFlag          true if psychological screening flagged emotional distress
     */
    public record PatientDropoutMetrics(
            int daysSinceLastCheckup,
            double appointmentCompliancePercent,
            boolean hasSystematicAbsencePattern,
            boolean hasWeightRegain,
            int daysSinceLastAppActivity,
            boolean hasEmotionalRiskFlag
    ) {
        public PatientDropoutMetrics {
            if (daysSinceLastCheckup < 0) {
                throw new IllegalArgumentException("daysSinceLastCheckup cannot be negative");
            }
            if (appointmentCompliancePercent < 0.0 || appointmentCompliancePercent > 100.0) {
                throw new IllegalArgumentException(
                        "appointmentCompliancePercent must be in [0, 100], received: "
                                + appointmentCompliancePercent);
            }
            if (daysSinceLastAppActivity < 0) {
                throw new IllegalArgumentException("daysSinceLastAppActivity cannot be negative");
            }
        }
    }

    /**
     * Output scoring result with the numeric risk score, categorized risk level,
     * and the list of contributing risk factors for clinical transparency.
     *
     * @param score          numeric risk score in [0, 100]
     * @param riskLevel      categorized risk level
     * @param activeFactors  list of human-readable risk factor descriptions that contributed
     */
    public record DropoutRiskResult(
            int score,
            RiskLevel riskLevel,
            List<String> activeFactors
    ) {}

    /**
     * Categorical risk level derived from the numeric score.
     */
    public enum RiskLevel {
        LOW, MODERATE, HIGH, CRITICAL
    }

    /**
     * Computes the dropout risk score for a patient given their current engagement metrics.
     *
     * <p>Scoring algorithm:
     * <ol>
     *   <li>+25 if {@code daysSinceLastCheckup > 45} — extended absence from clinical contact</li>
     *   <li>+20 if {@code appointmentCompliancePercent < 50%} — majority of appointments missed</li>
     *   <li>+20 if systematic absence pattern detected — behavioral indicator of disengagement</li>
     *   <li>+15 if weight regain observed — clinical indicator of program failure</li>
     *   <li>+15 if {@code daysSinceLastAppActivity > 30} — digital disengagement precedes clinical dropout</li>
     *   <li>+15 if emotional risk flag is active — psychosocial barrier to adherence</li>
     *   <li>-15 if {@code appointmentCompliancePercent >= 85%} — strong protective factor</li>
     * </ol>
     *
     * <p>Score is clamped to [0, 100] after all adjustments.
     *
     * @param metrics the patient's current engagement metrics
     * @return a DropoutRiskResult with score, risk level, and contributing factors
     */
    public DropoutRiskResult computeScore(PatientDropoutMetrics metrics) {
        int score = 0;
        List<String> activeFactors = new ArrayList<>();

        // Risk Factor 1: Extended clinical absence
        if (metrics.daysSinceLastCheckup() > 45) {
            score += 25;
            activeFactors.add("Sin control clínico hace " + metrics.daysSinceLastCheckup() + " días (>45 días)");
        }

        // Risk Factor 2: Low appointment compliance
        if (metrics.appointmentCompliancePercent() < 50.0) {
            score += 20;
            activeFactors.add(String.format("Cumplimiento de citas: %.0f%% (umbral <50%%)",
                    metrics.appointmentCompliancePercent()));
        }

        // Risk Factor 3: Systematic absence pattern
        if (metrics.hasSystematicAbsencePattern()) {
            score += 20;
            activeFactors.add("Patrón sistemático de inasistencia detectado");
        }

        // Risk Factor 4: Weight regain
        if (metrics.hasWeightRegain()) {
            score += 15;
            activeFactors.add("Rebote de peso identificado desde nadir postoperatorio");
        }

        // Risk Factor 5: Digital disengagement
        if (metrics.daysSinceLastAppActivity() > 30) {
            score += 15;
            activeFactors.add("Sin actividad en app hace " + metrics.daysSinceLastAppActivity() + " días (>30 días)");
        }

        // Risk Factor 6: Emotional/psychological risk
        if (metrics.hasEmotionalRiskFlag()) {
            score += 15;
            activeFactors.add("Bandera de riesgo emocional activa en tamizaje psicológico");
        }

        // Protective Factor: High appointment compliance
        if (metrics.appointmentCompliancePercent() >= 85.0) {
            score -= 15;
            activeFactors.add(String.format("PROTECTOR: Cumplimiento de citas excelente (%.0f%%)",
                    metrics.appointmentCompliancePercent()));
        }

        // Clamp score to valid range [0, 100]
        score = Math.max(0, Math.min(100, score));

        RiskLevel riskLevel = categorize(score);

        return new DropoutRiskResult(score, riskLevel, Collections.unmodifiableList(activeFactors));
    }

    /**
     * Categorizes a numeric score into a clinical risk level.
     *
     * @param score numeric risk score in [0, 100]
     * @return the corresponding RiskLevel
     */
    private RiskLevel categorize(int score) {
        if (score >= 80) return RiskLevel.CRITICAL;
        if (score >= 55) return RiskLevel.HIGH;
        if (score >= 30) return RiskLevel.MODERATE;
        return RiskLevel.LOW;
    }
}
