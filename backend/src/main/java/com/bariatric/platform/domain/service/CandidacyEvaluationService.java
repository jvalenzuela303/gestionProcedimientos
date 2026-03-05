package com.bariatric.platform.domain.service;

import com.bariatric.platform.domain.model.patient.CandidacyStatus;
import com.bariatric.platform.domain.model.patient.Comorbidity;
import com.bariatric.platform.domain.model.patient.Patient;
import com.bariatric.platform.domain.model.shared.ClinicalStatus;

import java.util.ArrayList;
import java.util.List;

/**
 * Domain service implementing IFSO 2022 bariatric surgical candidacy evaluation rules.
 *
 * <p>This service is the central clinical decision engine for patient eligibility.
 * It evaluates a patient's BMI and comorbidities against IFSO (International Federation
 * for the Surgery of Obesity and Metabolic Disorders) 2022 position statement criteria.
 *
 * <p>IFSO 2022 BMI thresholds:
 * <ul>
 *   <li>BMI >= 40: absolute indication regardless of comorbidities</li>
 *   <li>BMI 35-40 + at least one qualifying comorbidity: eligible with workup</li>
 *   <li>BMI 30-35 + T2DM (metabolic surgery): exceptional indication</li>
 *   <li>BMI < 30: not eligible under current guidelines</li>
 * </ul>
 *
 * <p>This is a pure Java domain service — no Spring context, no JPA, no infrastructure
 * dependencies. It is fully unit-testable in isolation.
 */
public class CandidacyEvaluationService {

    /**
     * Evaluates a patient's candidacy and returns the rich {@link CandidacyEvaluationResult}
     * used by the {@code HybridDecisionEngine} for AI/deterministic discrepancy detection.
     *
     * <p>This method adapts the sealed {@link CandidacyStatus} output into the richer
     * {@link CandidacyEvaluationResult} record, preserving applied rules, reasoning,
     * and missing mandatory studies for the hybrid engine to operate on.
     *
     * @param patient the patient aggregate to evaluate
     * @return a {@link CandidacyEvaluationResult} with status, reasoning, and audit data
     */
    public CandidacyEvaluationResult evaluateWithResult(Patient patient) {
        CandidacyStatus status = evaluate(patient);
        return switch (status) {
            case CandidacyStatus.NotEligible ne -> CandidacyEvaluationResult.noApto(
                    ne.reason(),
                    List.of("IFSO_2022_EVALUATION"));
            case CandidacyStatus.Pending p -> CandidacyEvaluationResult.pendiente(
                    "Candidato con estudios pendientes según criterios IFSO 2022",
                    List.of("IFSO_2022_EVALUATION"),
                    p.pendingItems(),
                    "Workup pre-operatorio incompleto");
            default -> CandidacyEvaluationResult.apto(
                    "Paciente cumple criterios IFSO 2022",
                    List.of("IFSO_2022_EVALUATION"),
                    List.of());
        };
    }

    /**
     * Evaluates a patient's bariatric surgical candidacy according to IFSO 2022 guidelines.
     *
     * <p>The evaluation considers:
     * <ol>
     *   <li>Absolute BMI threshold (>= 40)</li>
     *   <li>Borderline BMI (35-40) with qualifying comorbidity</li>
     *   <li>Exceptional metabolic surgery indication (30-35 + T2DM)</li>
     *   <li>Sub-threshold BMI (< 30)</li>
     * </ol>
     *
     * <p>When candidacy is established (not NotEligible), the method builds a comprehensive
     * list of mandatory and conditional pre-operative workup requirements based on
     * the patient's comorbidity profile.
     *
     * @param patient the patient aggregate to evaluate
     * @return a {@link CandidacyStatus} — either Eligible (after workup), Pending (missing items),
     *         or NotEligible (does not meet IFSO criteria)
     */
    public CandidacyStatus evaluate(Patient patient) {
        var anthropometric = patient.anthropometric();

        // Case 1: Below all surgical thresholds — immediate ineligibility
        if (anthropometric.isBelowSurgicalThreshold()) {
            return new CandidacyStatus.NotEligible(
                    "BMI " + anthropometric.bmi() + " is below the minimum IFSO 2022 threshold of 30. "
                    + "Bariatric surgery is not indicated. Recommend intensive lifestyle intervention."
            );
        }

        // Case 2: Exceptional range (BMI 30-35) — only T2DM qualifies (metabolic surgery)
        if (anthropometric.isInExceptionalRange()) {
            return evaluateExceptionalRange(patient);
        }

        // Case 3: Borderline range (BMI 35-40) — requires at least one qualifying comorbidity
        if (anthropometric.requiresQualifyingComorbidity()) {
            return evaluateBorderlineRange(patient);
        }

        // Case 4: Absolute indication (BMI >= 40) — candidacy is established pending workup
        return evaluateAbsoluteIndication(patient);
    }

    /**
     * Evaluates candidacy for patients in the exceptional BMI range (30-35).
     * Only T2DM (metabolic surgery indication) qualifies at this BMI range per IFSO 2022.
     *
     * @param patient the patient with BMI in 30-35 range
     * @return Pending if T2DM is present, NotEligible otherwise
     */
    private CandidacyStatus evaluateExceptionalRange(Patient patient) {
        if (!patient.hasDiabetesMellitusType2()) {
            return new CandidacyStatus.NotEligible(
                    "BMI " + patient.anthropometric().bmi() + " (30-35 range) without Type 2 Diabetes Mellitus. "
                    + "IFSO 2022: exceptional metabolic surgery requires T2DM. "
                    + "Patient should be referred for intensive medical management."
            );
        }

        // T2DM present — exceptional metabolic surgery indication
        List<String> pendingItems = new ArrayList<>();
        pendingItems.add("Endocrinology clearance for T2DM metabolic surgery indication");
        pendingItems.add("HbA1c and metabolic panel");
        pendingItems.addAll(buildMandatoryWorkup());
        pendingItems.addAll(buildConditionalWorkup(patient));

        return new CandidacyStatus.Pending(pendingItems);
    }

    /**
     * Evaluates candidacy for patients in the borderline BMI range (35-40).
     * Requires at least one qualifying comorbidity per IFSO 2022.
     *
     * @param patient the patient with BMI in 35-40 range
     * @return Pending if qualifying comorbidity present, NotEligible otherwise
     */
    private CandidacyStatus evaluateBorderlineRange(Patient patient) {
        if (!patient.hasQualifyingComorbidity()) {
            return new CandidacyStatus.NotEligible(
                    "BMI " + patient.anthropometric().bmi() + " (35-40 range) without qualifying comorbidity. "
                    + "IFSO 2022: at least one of HTA, T2DM, OSA, NASH, OHS, or CAD is required. "
                    + "Recommend weight loss program and re-evaluation at 6 months."
            );
        }

        List<String> pendingItems = new ArrayList<>();
        pendingItems.add("Comorbidity documentation and specialist clearance for: "
                + describeQualifyingComorbidities(patient));
        pendingItems.addAll(buildMandatoryWorkup());
        pendingItems.addAll(buildConditionalWorkup(patient));

        return new CandidacyStatus.Pending(pendingItems);
    }

    /**
     * Evaluates candidacy for patients with absolute indication (BMI >= 40).
     * Candidacy is established; workup is required to proceed to surgery.
     *
     * @param patient the patient with BMI >= 40
     * @return always Pending (candidacy established, workup required)
     */
    private CandidacyStatus evaluateAbsoluteIndication(Patient patient) {
        List<String> pendingItems = new ArrayList<>();
        pendingItems.addAll(buildMandatoryWorkup());
        pendingItems.addAll(buildConditionalWorkup(patient));

        return new CandidacyStatus.Pending(pendingItems);
    }

    /**
     * Builds the mandatory pre-operative workup items required for ALL bariatric
     * surgery candidates, regardless of BMI range.
     *
     * @return list of mandatory workup requirements
     */
    private List<String> buildMandatoryWorkup() {
        return List.of(
                "Cardiologist evaluation and cardiac clearance",
                "Anesthesiologist pre-operative assessment (ASA classification)",
                "Psychological evaluation and clearance",
                "Nutritionist evaluation and pre-operative dietary education",
                "Complete blood count, metabolic panel, lipid profile",
                "Abdominal ultrasound (cholecystolithiasis evaluation)",
                "Upper GI endoscopy (H. pylori screening and anatomy assessment)",
                "BMI-optimized chest X-ray",
                "Nutritional status: ferritin, B12, folate, vitamin D, zinc"
        );
    }

    /**
     * Builds conditional pre-operative workup items based on specific comorbidities
     * present in the patient's profile, following IFSO 2022 pre-op recommendations.
     *
     * @param patient the patient whose comorbidities determine conditional studies
     * @return list of conditional workup requirements based on comorbidity profile
     */
    private List<String> buildConditionalWorkup(Patient patient) {
        List<String> conditionalItems = new ArrayList<>();

        // OSA → Polysomnography mandatory per AASM guidelines
        if (patient.hasObstructiveSleepApnea()) {
            conditionalItems.add("Polysomnography (sleep study) — required for OSA management");
            conditionalItems.add("Pulmonology clearance for peri-operative CPAP protocol");
        }

        // Cardiovascular → Echo and stress test
        if (patient.hasCardiovascularComorbidity()) {
            conditionalItems.add("Echocardiogram (evaluate cardiac function for surgical risk)");
            conditionalItems.add("Stress test or nuclear perfusion study (if CAD present)");
        }

        // NASH → Hepatology evaluation
        if (patient.comorbidities().contains(Comorbidity.NON_ALCOHOLIC_STEATOHEPATITIS)) {
            conditionalItems.add("Hepatology evaluation (NASH severity assessment, cirrhosis exclusion)");
            conditionalItems.add("FibroScan or liver biopsy (if hepatology deems necessary)");
        }

        // Obesity Hypoventilation Syndrome → Arterial blood gas, spirometry
        if (patient.comorbidities().contains(Comorbidity.OBESITY_HYPOVENTILATION_SYNDROME)) {
            conditionalItems.add("Arterial blood gas analysis (baseline PaCO2/PaO2)");
            conditionalItems.add("Spirometry and pulmonary function tests");
            conditionalItems.add("Pulmonology clearance for peri-operative ventilation protocol");
        }

        // T2DM → HbA1c target, endocrinology clearance
        if (patient.hasDiabetesMellitusType2()) {
            conditionalItems.add("HbA1c < 9% required for elective surgery scheduling");
            conditionalItems.add("Endocrinology clearance for peri-operative insulin management");
        }

        // Psychiatric comorbidities → additional psychological evaluation
        boolean hasPsychiatricComorbidity = patient.comorbidities().contains(Comorbidity.DEPRESSION)
                || patient.comorbidities().contains(Comorbidity.ANXIETY_DISORDER);
        if (hasPsychiatricComorbidity) {
            conditionalItems.add("Psychiatry evaluation (stabilization of psychiatric condition required)");
            conditionalItems.add("Psychotropic medication review by psychiatrist for peri-operative adjustments");
        }

        return conditionalItems;
    }

    /**
     * Builds a human-readable description of the qualifying comorbidities present
     * for use in candidacy rationale documentation.
     *
     * @param patient the patient whose comorbidities are described
     * @return comma-separated list of qualifying comorbidity clinical names
     */
    private String describeQualifyingComorbidities(Patient patient) {
        StringBuilder sb = new StringBuilder();
        patient.comorbidities().stream()
                .filter(Comorbidity::isQualifyingForBorderlineBmi)
                .forEach(c -> {
                    if (!sb.isEmpty()) sb.append(", ");
                    sb.append(c.getClinicalName()).append(" (").append(c.getIcd10Code()).append(")");
                });
        return sb.toString();
    }
}
