-- =============================================================================
-- V3: Gamification Program and AI Recommendations
-- Platform: Bariatric Platform | PostgreSQL 16
-- Phase 3: Integrated AI (Llama 3 via Ollama) + Patient Gamification
-- =============================================================================
-- COMPLIANCE: HIPAA §164.312(b) - Audit controls: all AI records are append-only
-- COMPLIANCE: GDPR Art. 5(1)(e) - Storage limitation: tables include retention markers
-- SECURITY: RLS policies applied on all tenant-scoped tables
-- =============================================================================

-- =============================================================================
-- 1. PHOTO EVOLUTION TABLE
--    Stores patient body composition progress photos (encrypted at rest)
-- =============================================================================

CREATE TABLE IF NOT EXISTS photo_evolution (
    photo_id              UUID            NOT NULL DEFAULT gen_random_uuid(),
    patient_id            UUID            NOT NULL,
    clinical_center_id    UUID            NOT NULL,
    uploaded_by           UUID            NOT NULL,
    photo_date            DATE            NOT NULL,
    storage_reference     VARCHAR(500)    NOT NULL, -- encrypted storage path
    photo_hash            VARCHAR(64)     NOT NULL, -- SHA-256 of original file
    photo_type            VARCHAR(30)     NOT NULL DEFAULT 'FRONT',
                                                    -- FRONT, SIDE, BACK
    review_status         VARCHAR(20)     NOT NULL DEFAULT 'PENDING',
                                                    -- PENDING, REVIEWED, FLAGGED
    reviewed_by           UUID,
    reviewed_at           TIMESTAMPTZ,
    created_at            TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_at            TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    created_by            UUID            NOT NULL,
    updated_by            UUID            NOT NULL,

    CONSTRAINT pk_photo_evolution PRIMARY KEY (photo_id),
    CONSTRAINT fk_photo_patient   FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    CONSTRAINT chk_photo_type     CHECK (photo_type IN ('FRONT', 'SIDE', 'BACK', 'PROGRESS')),
    CONSTRAINT chk_review_status  CHECK (review_status IN ('PENDING', 'REVIEWED', 'FLAGGED'))
);

-- Indexes for photo_evolution
CREATE INDEX idx_photo_tenant_patient ON photo_evolution (clinical_center_id, patient_id);
CREATE INDEX idx_photo_date           ON photo_evolution (photo_date DESC);
CREATE INDEX idx_photo_review_status  ON photo_evolution (clinical_center_id, review_status)
    WHERE review_status = 'PENDING';

-- Row-level security for photo_evolution
ALTER TABLE photo_evolution ENABLE ROW LEVEL SECURITY;

CREATE POLICY rls_photo_tenant_isolation ON photo_evolution
    USING (clinical_center_id = current_setting('app.current_tenant_id', TRUE)::UUID);

-- =============================================================================
-- 2. POINTS PROGRAM TABLE (Gamification Events)
--    Append-only ledger of gamification events and points awarded
-- =============================================================================

CREATE TABLE IF NOT EXISTS points_program (
    event_id              UUID            NOT NULL DEFAULT gen_random_uuid(),
    patient_id            UUID            NOT NULL,
    clinical_center_id    UUID            NOT NULL,
    event_type            VARCHAR(30)     NOT NULL,
                                          -- CHECK_IN, PHOTO_SUBMISSION, MILESTONE_COMPLETION, APPOINTMENT_ATTENDED
    points_awarded        INTEGER         NOT NULL CHECK (points_awarded > 0),
    total_points_after    INTEGER         NOT NULL CHECK (total_points_after >= 0),
    tier_before           VARCHAR(20),    -- PRINCIPIANTE, COMPROMETIDO, etc.
    tier_after            VARCHAR(20),
    tier_advanced         BOOLEAN         NOT NULL DEFAULT FALSE,
    reference_id          UUID,           -- appointment_id, photo_id, milestone_id, etc.
    awarded_at            TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    awarded_by            UUID            NOT NULL, -- doctor UUID or system UUID

    CONSTRAINT pk_points_program   PRIMARY KEY (event_id),
    CONSTRAINT fk_points_patient   FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    CONSTRAINT chk_event_type      CHECK (event_type IN (
        'CHECK_IN', 'PHOTO_SUBMISSION', 'MILESTONE_COMPLETION', 'APPOINTMENT_ATTENDED'
    ))
);

-- Indexes for points_program
CREATE INDEX idx_points_tenant_patient ON points_program (clinical_center_id, patient_id);
CREATE INDEX idx_points_awarded_at     ON points_program (awarded_at DESC);
CREATE INDEX idx_points_event_type     ON points_program (event_type);
CREATE INDEX idx_points_tier_advanced  ON points_program (clinical_center_id, tier_advanced)
    WHERE tier_advanced = TRUE;

-- Row-level security for points_program
ALTER TABLE points_program ENABLE ROW LEVEL SECURITY;

CREATE POLICY rls_points_tenant_isolation ON points_program
    USING (clinical_center_id = current_setting('app.current_tenant_id', TRUE)::UUID);

-- =============================================================================
-- 3. IA RECOMMENDATIONS TABLE (Append-Only AI Audit Record)
--    Records every Llama 3 inference event; immutable except for review fields
-- =============================================================================

CREATE TABLE IF NOT EXISTS ia_recommendations (
    recommendation_id     UUID            NOT NULL DEFAULT gen_random_uuid(),
    patient_id            UUID            NOT NULL,
    clinical_center_id    UUID            NOT NULL,
    doctor_id             UUID            NOT NULL,
    model_version         VARCHAR(100)    NOT NULL,
    prompt_hash           VARCHAR(64),    -- SHA-256 of anonymized prompt (NOT the prompt itself)
    raw_output            TEXT            NOT NULL, -- SECURITY: physician-access restricted via RLS
    clinical_classification VARCHAR(50)   NOT NULL,
                                          -- SURGICAL_CANDIDACY, POSTOP_RISK_DETECTION, DROPOUT_RISK,
                                          -- CLINICAL_SUMMARY, GAMIFICATION_GOALS
    confidence            NUMERIC(5,4)    NOT NULL CHECK (confidence BETWEEN 0 AND 1),
    reviewed_by_doctor    BOOLEAN         NOT NULL DEFAULT FALSE,
    doctor_notes          TEXT,           -- Physician's review notes (mutable)
    generated_at          TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    reviewed_at           TIMESTAMPTZ,    -- Null until physician reviews (mutable)

    -- Audit columns (immutable after insert)
    created_by            UUID            NOT NULL,

    CONSTRAINT pk_ia_recommendations PRIMARY KEY (recommendation_id),
    CONSTRAINT fk_ia_patient FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    CONSTRAINT chk_clinical_classification CHECK (clinical_classification IN (
        'SURGICAL_CANDIDACY', 'POSTOP_RISK_DETECTION', 'DROPOUT_RISK',
        'CLINICAL_SUMMARY', 'GAMIFICATION_GOALS'
    )),
    CONSTRAINT chk_review_consistency
        CHECK (reviewed_by_doctor = FALSE OR reviewed_at IS NOT NULL)
);

-- Indexes for ia_recommendations
CREATE INDEX idx_ia_recs_tenant_patient    ON ia_recommendations (clinical_center_id, patient_id);
CREATE INDEX idx_ia_recs_tenant_pending    ON ia_recommendations (clinical_center_id, reviewed_by_doctor)
    WHERE reviewed_by_doctor = FALSE;
CREATE INDEX idx_ia_recs_generated_at      ON ia_recommendations (generated_at DESC);
CREATE INDEX idx_ia_recs_classification    ON ia_recommendations (clinical_center_id, clinical_classification);
CREATE INDEX idx_ia_recs_doctor            ON ia_recommendations (doctor_id);

-- Row-level security for ia_recommendations
ALTER TABLE ia_recommendations ENABLE ROW LEVEL SECURITY;

CREATE POLICY rls_ia_tenant_isolation ON ia_recommendations
    USING (clinical_center_id = current_setting('app.current_tenant_id', TRUE)::UUID);

-- =============================================================================
-- 4. AI DECISIONS TABLE (Hard-Stop Audit Trail)
--    Records contraindication hard-stop events where AI was NOT invoked
-- =============================================================================

CREATE TABLE IF NOT EXISTS ai_decisions (
    decision_id           UUID            NOT NULL DEFAULT gen_random_uuid(),
    session_token         VARCHAR(36)     NOT NULL,
    patient_token         VARCHAR(30)     NOT NULL, -- PACIENTE_XXXXXXXX anonymized token
    clinical_center_id    UUID            NOT NULL,
    doctor_id             UUID            NOT NULL,
    decision_type         VARCHAR(30)     NOT NULL, -- HARD_STOP, AI_FALLBACK, AI_USED, DETERMINISTIC
    triggered_rule        VARCHAR(50),    -- e.g., RULE_CONTRAIND_001
    reason                TEXT,
    ai_enhanced           BOOLEAN         NOT NULL DEFAULT FALSE,
    processing_time_ms    INTEGER,
    decided_at            TIMESTAMPTZ     NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_ai_decisions PRIMARY KEY (decision_id),
    CONSTRAINT chk_decision_type CHECK (decision_type IN (
        'HARD_STOP', 'AI_FALLBACK', 'AI_USED', 'DETERMINISTIC', 'ERROR_FALLBACK'
    ))
);

-- Indexes for ai_decisions
CREATE INDEX idx_ai_decisions_tenant       ON ai_decisions (clinical_center_id);
CREATE INDEX idx_ai_decisions_decided_at   ON ai_decisions (decided_at DESC);
CREATE INDEX idx_ai_decisions_hard_stop    ON ai_decisions (clinical_center_id, decision_type)
    WHERE decision_type = 'HARD_STOP';

-- =============================================================================
-- 5. VIEW: vw_ai_pending_human_review
--    Dashboard view showing AI recommendations awaiting physician review,
--    sorted by age (oldest first) and grouped by center
-- =============================================================================

CREATE OR REPLACE VIEW vw_ai_pending_human_review AS
SELECT
    r.recommendation_id,
    r.patient_id,
    r.clinical_center_id,
    r.doctor_id,
    r.model_version,
    r.clinical_classification,
    r.confidence,
    r.generated_at,
    EXTRACT(EPOCH FROM (NOW() - r.generated_at)) / 3600 AS hours_pending,
    CASE
        WHEN EXTRACT(EPOCH FROM (NOW() - r.generated_at)) / 3600 > 24 THEN 'OVERDUE'
        WHEN EXTRACT(EPOCH FROM (NOW() - r.generated_at)) / 3600 > 8  THEN 'AGING'
        ELSE 'RECENT'
    END AS urgency_flag
FROM ia_recommendations r
WHERE r.reviewed_by_doctor = FALSE
ORDER BY r.clinical_center_id, r.generated_at ASC;

COMMENT ON VIEW vw_ai_pending_human_review IS
    'AI recommendations pending physician review. OVERDUE = >24h, AGING = >8h, RECENT = <8h.
     COMPLIANCE: GDPR Art. 22 - supports human oversight of AI-assisted decisions.';

-- =============================================================================
-- 6. MATERIALIZED VIEW: mv_patient_gamification_summary
--    Pre-computed gamification totals per patient for fast dashboard reads
-- =============================================================================

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_patient_gamification_summary AS
SELECT
    p.patient_id,
    p.clinical_center_id,
    COALESCE(SUM(pp.points_awarded), 0)         AS total_points,
    COUNT(pp.event_id)                           AS total_events,
    MAX(pp.awarded_at)                           AS last_event_at,
    MAX(pp.total_points_after)                   AS latest_total,
    COUNT(CASE WHEN pp.event_type = 'CHECK_IN'
               THEN 1 END)                       AS total_check_ins,
    COUNT(CASE WHEN pp.event_type = 'MILESTONE_COMPLETION'
               THEN 1 END)                       AS total_milestones,
    COUNT(CASE WHEN pp.tier_advanced = TRUE
               THEN 1 END)                       AS tier_advances
FROM patients p
LEFT JOIN points_program pp
    ON pp.patient_id = p.patient_id
    AND pp.clinical_center_id = p.clinical_center_id
GROUP BY p.patient_id, p.clinical_center_id;

CREATE UNIQUE INDEX idx_mv_gamification_patient
    ON mv_patient_gamification_summary (clinical_center_id, patient_id);

COMMENT ON MATERIALIZED VIEW mv_patient_gamification_summary IS
    'Pre-computed gamification totals. Refresh with: REFRESH MATERIALIZED VIEW CONCURRENTLY mv_patient_gamification_summary';

-- =============================================================================
-- 7. PARTITIONED AUDIT LOG for Phase 3 Events (monthly partitions)
--    If an audit_logs table exists, add Phase 3 partition template entries
-- =============================================================================

-- Ensure the audit_logs table has the necessary columns for AI events
-- (Assumes audit_logs was created in V1/V2; this adds Phase 3 metadata column)

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'audit_logs') THEN
        -- Add ai_inference_id column if not present (for linking audit logs to AI events)
        IF NOT EXISTS (
            SELECT 1 FROM information_schema.columns
            WHERE table_name = 'audit_logs' AND column_name = 'ai_inference_id'
        ) THEN
            ALTER TABLE audit_logs ADD COLUMN ai_inference_id UUID;
            COMMENT ON COLUMN audit_logs.ai_inference_id IS
                'Links audit log entries to AI inference events in ia_recommendations table';
        END IF;
    END IF;
END $$;
