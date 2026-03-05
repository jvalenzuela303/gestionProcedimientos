-- =============================================================================
-- V9 — Add user_id to patients + create nutrition_logs table
-- COMPLIANCE: HIPAA — user_id links the patient record to the app user account
--             for self-service (GET /me) without exposing cross-tenant data.
-- =============================================================================

-- Add user_id column to patients so PATIENT role users can look up their own record.
-- Column is nullable: existing patients registered by doctors have no linked user.
ALTER TABLE patients
    ADD COLUMN IF NOT EXISTS user_id UUID REFERENCES users(id);

CREATE INDEX IF NOT EXISTS idx_patients_user_id ON patients(user_id);

-- =============================================================================
-- NUTRITION LOGS
-- Tracks daily dietary adherence for bariatric post-operative patients.
-- =============================================================================
CREATE TABLE IF NOT EXISTS nutrition_logs (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id          UUID NOT NULL REFERENCES patients(id),
    clinical_center_id  UUID NOT NULL REFERENCES clinical_centers(id),
    log_date            DATE NOT NULL,
    adherence_percent   INTEGER NOT NULL CHECK (adherence_percent BETWEEN 0 AND 100),
    meals_logged        INTEGER NOT NULL DEFAULT 0,
    target_meals        INTEGER NOT NULL DEFAULT 6,
    observations        TEXT,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (patient_id, log_date)
);

CREATE INDEX IF NOT EXISTS idx_nutrition_logs_patient_date
    ON nutrition_logs(patient_id, log_date DESC);

CREATE INDEX IF NOT EXISTS idx_nutrition_logs_tenant_date
    ON nutrition_logs(clinical_center_id, log_date DESC);

COMMENT ON TABLE nutrition_logs IS 'Daily nutritional adherence tracking for post-operative bariatric patients';
COMMENT ON COLUMN nutrition_logs.adherence_percent IS 'Percentage of daily nutritional plan followed (0-100)';
COMMENT ON COLUMN nutrition_logs.meals_logged IS 'Number of meals/intakes actually logged by the patient';
COMMENT ON COLUMN nutrition_logs.target_meals IS 'Target meals per day defined in the nutritional plan';

-- Row-Level Security — tenant isolation
ALTER TABLE nutrition_logs ENABLE ROW LEVEL SECURITY;
CREATE POLICY nutrition_logs_tenant ON nutrition_logs
    USING (clinical_center_id = current_setting('app.current_tenant', TRUE)::UUID);

-- Grant DML to app user (tables owned by bariatric_admin, Flyway runs as admin)
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE nutrition_logs TO bariatric_app;
