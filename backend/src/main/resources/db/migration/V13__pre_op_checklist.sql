-- =============================================================================
-- V13 — Pre-Operative Workup Checklist
--
-- Context:
--   Adds the pre_op_checklist_items table to track the IFSO-standard workup
--   required before bariatric surgery. Each item progresses through:
--     PENDING → PATIENT_REPORTED → CONFIRMED (or NOT_REQUIRED)
--
--   Patients can self-report completion; doctors confirm (or mark not required).
--   Row-level security enforces tenant isolation.
--
-- // COMPLIANCE: HIPAA — linked only via patient UUID (no PII in this table)
-- // COMPLIANCE: GDPR Art.17 — cascades on patient deletion
-- =============================================================================

CREATE TABLE pre_op_checklist_items (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id          UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
    clinical_center_id  UUID NOT NULL REFERENCES clinical_centers(id),
    item_name           VARCHAR(200) NOT NULL,
    category            VARCHAR(50) NOT NULL
                        CHECK (category IN ('laboratory','imaging','evaluation','specialty')),
    status              VARCHAR(30) NOT NULL DEFAULT 'PENDING'
                        CHECK (status IN ('PENDING','PATIENT_REPORTED','CONFIRMED','NOT_REQUIRED')),
    completed_by_id     UUID REFERENCES users(id),
    completed_at        TIMESTAMPTZ,
    notes               TEXT,
    sort_order          INTEGER NOT NULL DEFAULT 0,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ
);

CREATE INDEX idx_preop_items_patient
    ON pre_op_checklist_items(patient_id, clinical_center_id);

CREATE INDEX idx_preop_items_status
    ON pre_op_checklist_items(patient_id, status);

-- Reuse existing set_updated_at() trigger function (created in V1)
CREATE TRIGGER trg_preop_items_updated_at
    BEFORE UPDATE ON pre_op_checklist_items
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- Row-level security — each clinical center sees only its own patients' items
ALTER TABLE pre_op_checklist_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY preop_items_tenant ON pre_op_checklist_items
    USING (clinical_center_id = current_setting('app.current_tenant', TRUE)::UUID);

COMMENT ON TABLE pre_op_checklist_items IS
    'IFSO-standard pre-operative workup checklist items per patient. Added V13.';
COMMENT ON COLUMN pre_op_checklist_items.status IS
    'PENDING: not started | PATIENT_REPORTED: patient self-reported | CONFIRMED: doctor confirmed | NOT_REQUIRED: waived by doctor';
COMMENT ON COLUMN pre_op_checklist_items.sort_order IS
    'Display order within the checklist — lower values appear first.';

-- Grant DML to app user (table owned by bariatric_admin, Flyway runs as admin)
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE pre_op_checklist_items TO bariatric_app;
