package com.bariatric.platform.domain.model.record;

/**
 * Classification of clinical record types in the bariatric care pathway.
 *
 * <p>Each record type corresponds to a specific stage of the pre-operative or
 * post-operative bariatric workflow, enabling structured data collection and
 * appropriate specialization of the clinical record content.
 */
public enum RecordType {

    /**
     * The initial patient consultation with the bariatric surgeon.
     * Captures chief complaint, surgical history, BMI discussion, and preliminary plan.
     */
    INITIAL_CONSULTATION,

    /**
     * Pre-operative evaluation visit capturing workup results,
     * risk assessment, and surgical plan finalization.
     */
    PRE_OP_EVALUATION,

    /**
     * Post-operative follow-up visit (any visit after surgery).
     * Tracks weight loss progress, nutritional status, and complication monitoring.
     */
    POST_OP_FOLLOWUP,

    /**
     * Psychological evaluation required as part of the pre-operative workup.
     * Must be performed by a licensed psychologist or psychiatrist.
     */
    PSYCHOLOGICAL,

    /**
     * Nutritional evaluation and dietary education session.
     * Performed by a registered dietitian/nutritionist.
     */
    NUTRITIONAL,

    /**
     * Anesthesiology pre-operative assessment.
     * Determines ASA classification and peri-operative risk.
     */
    ANESTHESIA
}
