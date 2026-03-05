package com.bariatric.platform.domain.model.recommendation;

/**
 * Clinical classification of an AI-generated recommendation in the bariatric platform.
 *
 * <p>This enum governs the type of clinical analysis the Llama 3 engine performed.
 * Classification determines how a recommendation is reviewed and acted upon by
 * clinicians. SURGICAL_CANDIDACY decisions carry the highest clinical weight and
 * always require mandatory physician review before any downstream action.
 *
 * <p>GAMIFICATION_GOALS classifications have no direct clinical consequence and
 * may be applied automatically after doctor approval at the protocol level.
 */
public enum ClinicalClassification {

    /**
     * Evaluation of patient eligibility for bariatric surgery under IFSO criteria.
     * BMI thresholds, comorbidity burden, and psychological readiness are factored in.
     * Mandatory human review before candidacy status change.
     */
    SURGICAL_CANDIDACY,

    /**
     * Detection of postoperative risk signals: nutritional deficiencies, weight regain
     * patterns, dumping syndrome markers, or anastomotic leak indicators.
     * Triggers immediate clinical notification workflow.
     */
    POSTOP_RISK_DETECTION,

    /**
     * Prediction of patient dropout from the bariatric follow-up program.
     * Based on engagement metrics, appointment history, weight trajectory, and app usage.
     * Informs retention intervention strategies.
     */
    DROPOUT_RISK,

    /**
     * Concise executive summary of the patient's clinical trajectory for handoff
     * between care team members or for medico-legal documentation.
     */
    CLINICAL_SUMMARY,

    /**
     * Personalized gamification goal generation based on patient adherence profile.
     * Goals are clinical behavior targets (check-ins, photo submissions, milestones)
     * expressed through the points program to drive engagement.
     */
    GAMIFICATION_GOALS
}
