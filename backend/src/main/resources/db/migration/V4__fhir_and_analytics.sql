-- =============================================================================
-- V4: FHIR Interoperability and Analytics Views
-- Platform: Bariatric Platform | PostgreSQL 16
-- Phase 4: FHIR R4 Export Logging + Analytics Infrastructure
-- =============================================================================
-- COMPLIANCE: HIPAA §164.312(b) - Audit controls: FHIR exports are logged
-- COMPLIANCE: HIPAA §164.514(b) - De-identification in analytics views
-- =============================================================================

-- =============================================================================
-- 1. PSYCHOLOGICAL FOLLOW-UPS TABLE
--    Records psychological screening and follow-up sessions
-- =============================================================================

CREATE TABLE IF NOT EXISTS psychological_followups (
    followup_id             UUID            NOT NULL DEFAULT gen_random_uuid(),
    patient_id              UUID            NOT NULL,
    clinical_center_id      UUID            NOT NULL,
    psychologist_id         UUID            NOT NULL,
    followup_date           DATE            NOT NULL,
    followup_type           VARCHAR(30)     NOT NULL DEFAULT 'SCREENING',
                                            -- SCREENING, PRE_OP, POST_OP_3M, POST_OP_6M, POST_OP_12M, EMERGENCY
    emotional_risk_flag     BOOLEAN         NOT NULL DEFAULT FALSE,
    risk_level              VARCHAR(20),    -- LOW, MODERATE, HIGH, CRITICAL
    binge_eating_indicator  BOOLEAN         NOT NULL DEFAULT FALSE,
    anxiety_score           SMALLINT        CHECK (anxiety_score BETWEEN 0 AND 21), -- GAD-7 scale
    depression_score        SMALLINT        CHECK (depression_score BETWEEN 0 AND 27), -- PHQ-9 scale
    notes_encrypted         TEXT,           -- SECURITY: encrypted with column-level encryption
    next_followup_date      DATE,
    cleared_for_surgery     BOOLEAN,        -- NULL = pending, TRUE = cleared, FALSE = not cleared
    created_at              TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    created_by              UUID            NOT NULL,
    updated_by              UUID            NOT NULL,

    CONSTRAINT pk_psych_followups     PRIMARY KEY (followup_id),
    CONSTRAINT fk_psych_patient       FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    CONSTRAINT chk_psych_type         CHECK (followup_type IN (
        'SCREENING', 'PRE_OP', 'POST_OP_3M', 'POST_OP_6M', 'POST_OP_12M', 'EMERGENCY', 'ROUTINE'
    )),
    CONSTRAINT chk_psych_risk_level   CHECK (risk_level IN ('LOW', 'MODERATE', 'HIGH', 'CRITICAL') OR risk_level IS NULL)
);

-- Indexes for psychological_followups
CREATE INDEX idx_psych_tenant_patient   ON psychological_followups (clinical_center_id, patient_id);
CREATE INDEX idx_psych_followup_date    ON psychological_followups (followup_date DESC);
CREATE INDEX idx_psych_risk_flag        ON psychological_followups (clinical_center_id, emotional_risk_flag)
    WHERE emotional_risk_flag = TRUE;
CREATE INDEX idx_psych_pending_surgery  ON psychological_followups (cleared_for_surgery)
    WHERE cleared_for_surgery IS NULL;

-- Row-level security for psychological_followups
ALTER TABLE psychological_followups ENABLE ROW LEVEL SECURITY;

CREATE POLICY rls_psych_tenant_isolation ON psychological_followups
    USING (clinical_center_id = current_setting('app.current_tenant_id', TRUE)::UUID);

-- =============================================================================
-- 2. FHIR EXPORT LOG TABLE
--    Audit trail for all FHIR resource exports (PHI disclosure tracking)
-- =============================================================================

CREATE TABLE IF NOT EXISTS fhir_export_log (
    export_id               UUID            NOT NULL DEFAULT gen_random_uuid(),
    clinical_center_id      UUID            NOT NULL,
    requesting_user_id      UUID            NOT NULL,
    patient_id              UUID,           -- NULL for bulk exports
    resource_type           VARCHAR(50)     NOT NULL, -- Patient, Bundle, DocumentReference, etc.
    fhir_version            VARCHAR(10)     NOT NULL DEFAULT 'R4',
    operation               VARCHAR(30)     NOT NULL, -- read, search-type, $everything
    bundle_size             INTEGER,        -- number of resources in bundle export
    response_code           SMALLINT        NOT NULL, -- HTTP response code
    request_ip_hash         VARCHAR(64),    -- SHA-256 of requesting IP (not stored plaintext)
    user_agent              VARCHAR(255),
    exported_at             TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    duration_ms             INTEGER,

    CONSTRAINT pk_fhir_export_log PRIMARY KEY (export_id),
    CONSTRAINT chk_fhir_version CHECK (fhir_version IN ('R4', 'R5'))
);

-- Indexes for fhir_export_log
CREATE INDEX idx_fhir_export_tenant      ON fhir_export_log (clinical_center_id);
CREATE INDEX idx_fhir_export_patient     ON fhir_export_log (patient_id) WHERE patient_id IS NOT NULL;
CREATE INDEX idx_fhir_export_user        ON fhir_export_log (requesting_user_id);
CREATE INDEX idx_fhir_export_date        ON fhir_export_log (exported_at DESC);

COMMENT ON TABLE fhir_export_log IS
    'COMPLIANCE: HIPAA §164.308(a)(3) - Workforce access management: tracks all PHI disclosures
     via FHIR API. Required for audit trail of protected health information access.';

-- =============================================================================
-- 3. VIEW: v_monthly_surgery_trends
--    Monthly aggregation of surgery volume and type distribution
-- =============================================================================

CREATE OR REPLACE VIEW v_monthly_surgery_trends AS
SELECT
    DATE_TRUNC('month', s.scheduled_at)                         AS surgery_month,
    s.clinical_center_id,
    COUNT(*)                                                     AS total_surgeries,
    COUNT(CASE WHEN s.surgery_type = 'SLEEVE'   THEN 1 END)     AS sleeve_count,
    COUNT(CASE WHEN s.surgery_type = 'BYPASS'   THEN 1 END)     AS bypass_count,
    COUNT(CASE WHEN s.surgery_type = 'BAND'     THEN 1 END)     AS band_count,
    COUNT(CASE WHEN s.surgery_type = 'REVISION' THEN 1 END)     AS revision_count,
    COUNT(CASE WHEN s.status = 'COMPLETED'      THEN 1 END)     AS completed_count,
    COUNT(CASE WHEN s.status = 'CANCELLED'      THEN 1 END)     AS cancelled_count,
    ROUND(
        COUNT(CASE WHEN s.status = 'COMPLETED' THEN 1 END)::NUMERIC
        / NULLIF(COUNT(*), 0) * 100, 2
    )                                                            AS completion_rate_pct
FROM surgeries s
WHERE s.status IN ('COMPLETED', 'CANCELLED')
  AND s.scheduled_at IS NOT NULL
GROUP BY DATE_TRUNC('month', s.scheduled_at), s.clinical_center_id
ORDER BY surgery_month DESC, s.clinical_center_id;

COMMENT ON VIEW v_monthly_surgery_trends IS
    'Monthly surgery volume and type distribution by clinical center.
     COMPLIANCE: HIPAA §164.514(b) - De-identified aggregate statistics.
     Used by AnalyticsController for center director dashboards.';

-- =============================================================================
-- 4. VIEW: v_dropout_cohort_analysis
--    Monthly cohort analysis for dropout rate computation
-- =============================================================================

CREATE OR REPLACE VIEW v_dropout_cohort_analysis AS
WITH cohort_base AS (
    SELECT
        p.patient_id,
        p.clinical_center_id,
        DATE_TRUNC('month', p.created_at)                       AS registration_month,
        p.created_at                                            AS registration_date,
        p.lifecycle_stage
    FROM patients p
    WHERE p.created_at IS NOT NULL
),
last_contact AS (
    -- Most recent clinical contact per patient
    SELECT
        patient_id,
        MAX(GREATEST(
            COALESCE((SELECT MAX(scheduled_at) FROM surgeries
                      WHERE patient_id = p.patient_id), '2000-01-01'),
            COALESCE((SELECT MAX(awarded_at) FROM points_program
                      WHERE patient_id = p.patient_id), '2000-01-01'),
            p.updated_at
        )) AS last_contact_date
    FROM patients p
    GROUP BY patient_id, updated_at
),
dropout_classification AS (
    SELECT
        cb.patient_id,
        cb.clinical_center_id,
        cb.registration_month,
        lc.last_contact_date,
        EXTRACT(DAY FROM NOW() - lc.last_contact_date)           AS days_since_contact,
        CASE
            WHEN EXTRACT(DAY FROM NOW() - lc.last_contact_date) > 90 THEN TRUE
            ELSE FALSE
        END AS is_dropout
    FROM cohort_base cb
    JOIN last_contact lc ON lc.patient_id = cb.patient_id
)
SELECT
    registration_month,
    clinical_center_id,
    COUNT(patient_id)                                            AS cohort_size,
    COUNT(CASE WHEN is_dropout = TRUE THEN 1 END)               AS dropout_count,
    ROUND(
        COUNT(CASE WHEN is_dropout = TRUE THEN 1 END)::NUMERIC
        / NULLIF(COUNT(patient_id), 0) * 100, 2
    )                                                            AS dropout_rate_pct,
    AVG(days_since_contact)                                      AS avg_days_since_contact
FROM dropout_classification
-- COMPLIANCE: Minimum cell size of 5 to prevent re-identification
WHERE (SELECT COUNT(*) FROM patients p
       WHERE DATE_TRUNC('month', p.created_at) = dropout_classification.registration_month
       AND p.clinical_center_id = dropout_classification.clinical_center_id) >= 5
GROUP BY registration_month, clinical_center_id
ORDER BY registration_month DESC, clinical_center_id;

COMMENT ON VIEW v_dropout_cohort_analysis IS
    'Monthly cohort dropout rate analysis per clinical center.
     COMPLIANCE: HIPAA §164.514(b) - Minimum cell size of 5 enforced to prevent re-identification.
     Used by DropoutRiskScheduler and AnalyticsController.';

-- =============================================================================
-- 5. VIEW: v_ai_program_metrics
--    Aggregate AI recommendation metrics for operational monitoring
-- =============================================================================

CREATE OR REPLACE VIEW v_ai_program_metrics AS
SELECT
    DATE_TRUNC('month', generated_at)                           AS metric_month,
    clinical_center_id,
    COUNT(*)                                                     AS total_recommendations,
    COUNT(CASE WHEN reviewed_by_doctor = TRUE THEN 1 END)       AS reviewed_count,
    COUNT(CASE WHEN reviewed_by_doctor = FALSE THEN 1 END)      AS pending_review_count,
    ROUND(AVG(EXTRACT(EPOCH FROM (reviewed_at - generated_at)) / 3600)::NUMERIC, 2)
                                                                 AS avg_review_hours,
    ROUND(AVG(confidence)::NUMERIC, 3)                          AS avg_confidence,
    COUNT(CASE WHEN clinical_classification = 'SURGICAL_CANDIDACY' THEN 1 END)
                                                                 AS candidacy_evals,
    COUNT(CASE WHEN clinical_classification = 'DROPOUT_RISK' THEN 1 END)
                                                                 AS dropout_predictions,
    COUNT(CASE WHEN clinical_classification = 'POSTOP_RISK_DETECTION' THEN 1 END)
                                                                 AS postop_risk_detections,
    COUNT(CASE WHEN clinical_classification = 'GAMIFICATION_GOALS' THEN 1 END)
                                                                 AS gamification_goals_generated
FROM ia_recommendations
GROUP BY DATE_TRUNC('month', generated_at), clinical_center_id
ORDER BY metric_month DESC, clinical_center_id;

COMMENT ON VIEW v_ai_program_metrics IS
    'Monthly AI recommendation program metrics by clinical center.
     Tracks review compliance (GDPR Art. 22), confidence trends, and classification distribution.';

-- =============================================================================
-- 6. FUNCTION: fn_get_center_kpis
--    Computes KPI summary for a given center and date range
--    Called by GetCenterKpisUseCase via JdbcTemplate
-- =============================================================================

CREATE OR REPLACE FUNCTION fn_get_center_kpis(
    p_clinical_center_id    UUID,
    p_from                  DATE,
    p_to                    DATE
)
RETURNS TABLE (
    total_patients              BIGINT,
    in_evaluation_count         BIGINT,
    eligible_count              BIGINT,
    surgeries_completed         BIGINT,
    surgery_conversion_rate     NUMERIC,
    dropout_count               BIGINT,
    dropout_rate                NUMERIC,
    avg_days_to_surgery         NUMERIC,
    postop_3m_compliance        NUMERIC,
    postop_12m_compliance       NUMERIC,
    total_ai_generated          BIGINT,
    total_ai_reviewed           BIGINT,
    avg_points_per_patient      NUMERIC
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        -- Patient volume
        (SELECT COUNT(*) FROM patients p
         WHERE p.clinical_center_id = p_clinical_center_id
           AND p.created_at::DATE BETWEEN p_from AND p_to)
                                                                    AS total_patients,

        (SELECT COUNT(*) FROM patients p
         WHERE p.clinical_center_id = p_clinical_center_id
           AND p.lifecycle_stage IN ('CLINICAL_EVALUATION', 'PRE_OPERATIVE_WORKUP')
           AND p.created_at::DATE BETWEEN p_from AND p_to)
                                                                    AS in_evaluation_count,

        (SELECT COUNT(*) FROM patients p
         WHERE p.clinical_center_id = p_clinical_center_id
           AND p.lifecycle_stage = 'SURGERY_SCHEDULED'
           AND p.created_at::DATE BETWEEN p_from AND p_to)
                                                                    AS eligible_count,

        -- Surgery conversion
        (SELECT COUNT(*) FROM surgeries s
         WHERE s.clinical_center_id = p_clinical_center_id
           AND s.status = 'COMPLETED'
           AND s.scheduled_at::DATE BETWEEN p_from AND p_to)
                                                                    AS surgeries_completed,

        (SELECT ROUND(
            COUNT(CASE WHEN s.status = 'COMPLETED' THEN 1 END)::NUMERIC
            / NULLIF(COUNT(*), 0) * 100, 2
         ) FROM surgeries s
         WHERE s.clinical_center_id = p_clinical_center_id
           AND s.scheduled_at::DATE BETWEEN p_from AND p_to)
                                                                    AS surgery_conversion_rate,

        -- Dropout
        (SELECT COUNT(*) FROM patients p
         WHERE p.clinical_center_id = p_clinical_center_id
           AND p.lifecycle_stage = 'DROPOUT'
           AND p.created_at::DATE BETWEEN p_from AND p_to)
                                                                    AS dropout_count,

        (SELECT ROUND(
            COUNT(CASE WHEN p.lifecycle_stage = 'DROPOUT' THEN 1 END)::NUMERIC
            / NULLIF(COUNT(*), 0) * 100, 2
         ) FROM patients p
         WHERE p.clinical_center_id = p_clinical_center_id
           AND p.created_at::DATE BETWEEN p_from AND p_to)
                                                                    AS dropout_rate,

        -- Time to surgery
        (SELECT ROUND(AVG(
            EXTRACT(DAY FROM s.scheduled_at - p.created_at)
         )::NUMERIC, 1)
         FROM surgeries s
         JOIN patients p ON p.patient_id = s.patient_id
         WHERE s.clinical_center_id = p_clinical_center_id
           AND s.status = 'COMPLETED'
           AND s.scheduled_at::DATE BETWEEN p_from AND p_to)
                                                                    AS avg_days_to_surgery,

        -- Post-op compliance (3-month milestone)
        (SELECT ROUND(
            COUNT(pp.event_id)::NUMERIC
            / NULLIF(
                (SELECT COUNT(*) FROM surgeries s2
                 WHERE s2.clinical_center_id = p_clinical_center_id
                   AND s2.status = 'COMPLETED'
                   AND s2.scheduled_at::DATE BETWEEN p_from - INTERVAL '90 days' AND p_to), 0
            ) * 100, 2
         ) FROM points_program pp
           JOIN surgeries s3 ON s3.patient_id = pp.patient_id
         WHERE pp.clinical_center_id = p_clinical_center_id
           AND pp.event_type = 'MILESTONE_COMPLETION'
           AND ABS(EXTRACT(DAY FROM pp.awarded_at - (s3.scheduled_at + INTERVAL '90 days'))) <= 14)
                                                                    AS postop_3m_compliance,

        -- Post-op compliance (12-month milestone)
        (SELECT ROUND(
            COUNT(pp.event_id)::NUMERIC
            / NULLIF(
                (SELECT COUNT(*) FROM surgeries s4
                 WHERE s4.clinical_center_id = p_clinical_center_id
                   AND s4.status = 'COMPLETED'
                   AND s4.scheduled_at::DATE BETWEEN p_from - INTERVAL '365 days' AND p_to), 0
            ) * 100, 2
         ) FROM points_program pp
           JOIN surgeries s5 ON s5.patient_id = pp.patient_id
         WHERE pp.clinical_center_id = p_clinical_center_id
           AND pp.event_type = 'MILESTONE_COMPLETION'
           AND ABS(EXTRACT(DAY FROM pp.awarded_at - (s5.scheduled_at + INTERVAL '365 days'))) <= 14)
                                                                    AS postop_12m_compliance,

        -- AI metrics
        (SELECT COUNT(*) FROM ia_recommendations r
         WHERE r.clinical_center_id = p_clinical_center_id
           AND r.generated_at::DATE BETWEEN p_from AND p_to)
                                                                    AS total_ai_generated,

        (SELECT COUNT(*) FROM ia_recommendations r
         WHERE r.clinical_center_id = p_clinical_center_id
           AND r.reviewed_by_doctor = TRUE
           AND r.reviewed_at::DATE BETWEEN p_from AND p_to)
                                                                    AS total_ai_reviewed,

        -- Gamification
        (SELECT ROUND(AVG(sub.patient_total), 2)
         FROM (
             SELECT patient_id, SUM(points_awarded) AS patient_total
             FROM points_program
             WHERE clinical_center_id = p_clinical_center_id
               AND awarded_at::DATE BETWEEN p_from AND p_to
             GROUP BY patient_id
         ) sub)                                                      AS avg_points_per_patient;
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER;

COMMENT ON FUNCTION fn_get_center_kpis IS
    'Computes the KPI dashboard summary for a clinical center over a date range.
     COMPLIANCE: HIPAA §164.514(b) - Returns aggregate statistics only; no individual patient data.
     Called by GetCenterKpisUseCase via JdbcTemplate.';
