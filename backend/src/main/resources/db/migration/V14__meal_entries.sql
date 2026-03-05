-- V14: Meal entries — individual food/meal logging for bariatric patients.
--
-- Each row captures one food item or meal for a patient on a given calendar date.
-- Patients can log multiple entries per day (one per meal type).
-- This table is tenant-isolated via RLS.
--
-- COMPLIANCE: HIPAA — linked to patients only via synthetic UUID; no PHI columns.

CREATE TABLE meal_entries (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id          UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
    clinical_center_id  UUID NOT NULL REFERENCES clinical_centers(id),
    log_date            DATE NOT NULL,
    meal_type           VARCHAR(20) NOT NULL
                        CHECK (meal_type IN (
                            'BREAKFAST', 'MID_MORNING', 'LUNCH',
                            'AFTERNOON', 'DINNER', 'SNACK')),
    food_name           VARCHAR(200) NOT NULL,
    quantity            VARCHAR(100),
    notes               TEXT,
    logged_at           TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_meal_entries_patient_date
    ON meal_entries(patient_id, clinical_center_id, log_date);

ALTER TABLE meal_entries ENABLE ROW LEVEL SECURITY;

CREATE POLICY meal_entries_tenant ON meal_entries
    USING (clinical_center_id = current_setting('app.current_tenant', TRUE)::UUID);

-- Grant DML to app user (table owned by bariatric_admin, Flyway runs as admin)
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE meal_entries TO bariatric_app;
