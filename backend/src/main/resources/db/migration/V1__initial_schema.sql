-- =============================================================================
-- Bariatric Platform — Initial Database Schema
-- COMPLIANCE: HIPAA 45 CFR §164.312 — Technical safeguards
-- COMPLIANCE: GDPR Art. 32 — Security of processing
-- =============================================================================

-- ===== EXTENSIONS =====
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "pg_trgm"; -- For clinical text search

-- =============================================================================
-- CLINICAL CENTERS (Tenants)
-- =============================================================================
CREATE TABLE clinical_centers (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name                    VARCHAR(200) NOT NULL,
    tax_id                  VARCHAR(50),
    address                 TEXT,
    time_zone               VARCHAR(50) NOT NULL DEFAULT 'America/Mexico_City',
    max_daily_surgeries     INTEGER NOT NULL DEFAULT 5,
    data_retention_months   INTEGER NOT NULL DEFAULT 84, -- 7 years (HIPAA minimum)
    is_active               BOOLEAN NOT NULL DEFAULT TRUE,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ,
    created_by              UUID
);

COMMENT ON TABLE clinical_centers IS 'Tenant table — each record represents an isolated clinical center';
COMMENT ON COLUMN clinical_centers.max_daily_surgeries IS 'Maximum surgery capacity slots per day for this center';
COMMENT ON COLUMN clinical_centers.data_retention_months IS 'HIPAA/GDPR data retention period in months';

-- =============================================================================
-- USERS
-- =============================================================================
CREATE TABLE users (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    username                VARCHAR(254) NOT NULL UNIQUE,
    -- SECURITY: BCrypt hash (cost 12+) — never plaintext
    password_hash           VARCHAR(255) NOT NULL,
    is_active               BOOLEAN NOT NULL DEFAULT TRUE,
    is_locked               BOOLEAN NOT NULL DEFAULT FALSE,
    failed_login_attempts   INTEGER NOT NULL DEFAULT 0,
    locked_at               TIMESTAMPTZ,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ,
    created_by              UUID
);

CREATE INDEX idx_users_username ON users(username);
COMMENT ON COLUMN users.password_hash IS 'BCrypt hash — NEVER store plaintext passwords';

CREATE TABLE user_roles (
    user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    role        VARCHAR(20) NOT NULL CHECK (role IN ('PATIENT', 'DOCTOR', 'ADMIN')),
    PRIMARY KEY (user_id, role)
);

-- =============================================================================
-- DOCTOR → CLINICAL CENTER ASSIGNMENTS (Many-to-Many)
-- =============================================================================
CREATE TABLE doctor_center_assignments (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    doctor_id           UUID NOT NULL REFERENCES users(id),
    clinical_center_id  UUID NOT NULL REFERENCES clinical_centers(id),
    is_active           BOOLEAN NOT NULL DEFAULT TRUE,
    assigned_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    effective_from      DATE NOT NULL DEFAULT CURRENT_DATE,
    effective_to        DATE,
    assigned_by         UUID,
    UNIQUE (doctor_id, clinical_center_id, effective_from)
);

CREATE INDEX idx_dca_doctor ON doctor_center_assignments(doctor_id) WHERE is_active = TRUE;
CREATE INDEX idx_dca_center ON doctor_center_assignments(clinical_center_id) WHERE is_active = TRUE;

-- =============================================================================
-- PATIENTS
-- COMPLIANCE: All *_token columns contain vault tokens — never plaintext PHI
-- COMPLIANCE: HIPAA 45 CFR §164.514(b) — De-identification via tokenization
-- =============================================================================
CREATE TABLE patients (
    id                          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    -- TENANT DISCRIMINATOR — all queries MUST include this column
    clinical_center_id          UUID NOT NULL REFERENCES clinical_centers(id),

    -- TOKENIZED PII — vault token references only
    name_token                  VARCHAR(100) NOT NULL,
    date_of_birth_token         VARCHAR(100) NOT NULL,
    phone_token                 VARCHAR(100) NOT NULL,
    email_token                 VARCHAR(100) NOT NULL,
    national_id_token           VARCHAR(100) NOT NULL,
    address_token               VARCHAR(100),

    -- ANTHROPOMETRIC DATA (clinical, not PII per HIPAA Safe Harbor)
    weight_kg                   DECIMAL(7,2) NOT NULL,
    height_cm                   DECIMAL(6,2) NOT NULL,

    -- COMORBIDITIES (comma-separated ICD-10 codes)
    comorbidity_codes           VARCHAR(500),

    -- CANDIDACY STATUS
    candidacy_status            VARCHAR(20) CHECK (candidacy_status IN ('ELIGIBLE', 'PENDING', 'NOT_ELIGIBLE')),
    candidacy_reason            VARCHAR(2000),
    candidacy_pending_items     TEXT,

    -- LIFECYCLE
    lifecycle_stage             VARCHAR(50) NOT NULL DEFAULT 'REGISTRATION'
                                CHECK (lifecycle_stage IN (
                                    'REGISTRATION', 'CANDIDACY_EVALUATION', 'PRE_OP_WORKUP',
                                    'SURGERY_SCHEDULED', 'POST_OPERATIVE_FOLLOW_UP',
                                    'LONG_TERM_RETENTION', 'ABANDONED'
                                )),

    -- DIGITAL CONSENT
    consent_at                  TIMESTAMPTZ,
    consent_ip_hash             VARCHAR(64),  -- SHA-256 of IP — never raw IP
    consent_document_version    VARCHAR(50),
    consent_esignature_hash     VARCHAR(64),  -- SHA-256 of e-signature
    consent_ai_training         BOOLEAN NOT NULL DEFAULT FALSE,
    consent_research            BOOLEAN NOT NULL DEFAULT FALSE,

    -- AUDIT METADATA
    created_at                  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at                  TIMESTAMPTZ,
    created_by                  UUID NOT NULL,
    updated_by                  UUID
);

-- PERFORMANCE: Composite indexes for common query patterns
CREATE INDEX idx_patients_tenant ON patients(clinical_center_id);
CREATE INDEX idx_patients_tenant_status ON patients(clinical_center_id, candidacy_status);
CREATE INDEX idx_patients_tenant_lifecycle ON patients(clinical_center_id, lifecycle_stage);
CREATE INDEX idx_patients_created ON patients(created_at DESC);

COMMENT ON TABLE patients IS 'Core patient table — all PII columns contain vault tokens';
COMMENT ON COLUMN patients.clinical_center_id IS 'TENANT DISCRIMINATOR — mandatory in all queries';
COMMENT ON COLUMN patients.name_token IS 'HashiCorp Vault token for patient name — not plaintext';
COMMENT ON COLUMN patients.consent_ip_hash IS 'SHA-256 hash of consent IP — GDPR data minimization';

-- =============================================================================
-- CLINICAL RECORDS (Append-Only, Versioned)
-- COMPLIANCE: HIPAA 45 CFR §164.312(c)(2) — PHI integrity mechanism
-- =============================================================================
CREATE TABLE clinical_records (
    id                          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id                  UUID NOT NULL REFERENCES patients(id),
    clinical_center_id          UUID NOT NULL REFERENCES clinical_centers(id),
    doctor_id                   UUID NOT NULL REFERENCES users(id),
    record_type                 VARCHAR(30) NOT NULL
                                CHECK (record_type IN (
                                    'INITIAL_CONSULTATION', 'PRE_OP_EVALUATION',
                                    'POST_OP_FOLLOWUP', 'PSYCHOLOGICAL',
                                    'NUTRITIONAL', 'ANESTHESIA'
                                )),
    -- COMPLIANCE: AES-256-GCM encrypted content — application-level encryption
    evolution_text_encrypted    TEXT NOT NULL,
    version_number              INTEGER NOT NULL DEFAULT 1 CHECK (version_number >= 1),
    -- Self-reference for version chain
    previous_version_id         UUID REFERENCES clinical_records(id),
    -- Non-repudiation: doctor's digital signature
    digital_signature           VARCHAR(1024) NOT NULL,
    signed_at                   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_at                  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_crecords_patient_tenant ON clinical_records(patient_id, clinical_center_id);
CREATE INDEX idx_crecords_doctor ON clinical_records(doctor_id, clinical_center_id);
CREATE INDEX idx_crecords_type ON clinical_records(record_type, clinical_center_id);
CREATE INDEX idx_crecords_created ON clinical_records(created_at DESC);

COMMENT ON TABLE clinical_records IS 'Append-only clinical records — never UPDATE or DELETE';
COMMENT ON COLUMN clinical_records.evolution_text_encrypted IS 'AES-256-GCM encrypted clinical note — decrypt at application layer';
COMMENT ON COLUMN clinical_records.digital_signature IS 'SHA-256(doctorId+patientId+evolutionText+timestamp) signed with doctor private key';

-- =============================================================================
-- SURGERIES
-- =============================================================================
CREATE TABLE surgeries (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id              UUID NOT NULL REFERENCES patients(id),
    clinical_center_id      UUID NOT NULL REFERENCES clinical_centers(id),
    surgeon_id              UUID NOT NULL REFERENCES users(id),
    scheduled_at            TIMESTAMPTZ NOT NULL,
    surgery_type            VARCHAR(20) NOT NULL
                            CHECK (surgery_type IN ('SLEEVE', 'BYPASS', 'BAND', 'REVISION', 'MINI_BYPASS')),
    status                  VARCHAR(20) NOT NULL DEFAULT 'SCHEDULED'
                            CHECK (status IN ('SCHEDULED', 'IN_PROGRESS', 'COMPLETED', 'CANCELLED')),
    operating_room_id       UUID NOT NULL,
    capacity_slot           INTEGER NOT NULL DEFAULT 1 CHECK (capacity_slot BETWEEN 1 AND 4),
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by              UUID NOT NULL,
    updated_at              TIMESTAMPTZ,
    -- Prevents OR double-booking at database level
    CONSTRAINT uk_surgery_or_slot UNIQUE (clinical_center_id, operating_room_id, scheduled_at)
);

CREATE INDEX idx_surgeries_tenant ON surgeries(clinical_center_id);
CREATE INDEX idx_surgeries_patient_tenant ON surgeries(patient_id, clinical_center_id);
CREATE INDEX idx_surgeries_scheduled ON surgeries(clinical_center_id, scheduled_at);
CREATE INDEX idx_surgeries_status ON surgeries(clinical_center_id, status);

COMMENT ON COLUMN surgeries.capacity_slot IS 'Slots consumed: 1 standard, 2 revision (extended OR time)';

-- =============================================================================
-- APPOINTMENTS (Clinical Visits)
-- =============================================================================
CREATE TABLE appointments (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id              UUID NOT NULL REFERENCES patients(id),
    clinical_center_id      UUID NOT NULL REFERENCES clinical_centers(id),
    doctor_id               UUID NOT NULL REFERENCES users(id),
    appointment_type        VARCHAR(50) NOT NULL,
    start_time              TIMESTAMPTZ NOT NULL,
    end_time                TIMESTAMPTZ NOT NULL,
    status                  VARCHAR(20) NOT NULL DEFAULT 'SCHEDULED'
                            CHECK (status IN ('SCHEDULED', 'CONFIRMED', 'COMPLETED', 'CANCELLED', 'NO_SHOW')),
    notes                   TEXT,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by              UUID NOT NULL,
    updated_at              TIMESTAMPTZ,
    CONSTRAINT chk_appointment_times CHECK (end_time > start_time)
);

CREATE INDEX idx_appointments_tenant ON appointments(clinical_center_id);
CREATE INDEX idx_appointments_doctor_date ON appointments(doctor_id, start_time);
CREATE INDEX idx_appointments_patient ON appointments(patient_id, clinical_center_id);

-- =============================================================================
-- AI RECOMMENDATIONS
-- Append-only — only reviewedByDoctor and doctorNotes can be updated
-- =============================================================================
CREATE TABLE ia_recommendations (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    patient_id              UUID NOT NULL REFERENCES patients(id),
    doctor_id               UUID NOT NULL REFERENCES users(id),
    clinical_center_id      UUID NOT NULL REFERENCES clinical_centers(id),
    model_version           VARCHAR(100) NOT NULL,
    prompt_hash             VARCHAR(64) NOT NULL, -- SHA-256 of the prompt
    raw_output              TEXT NOT NULL,
    clinical_classification VARCHAR(100),
    confidence              DECIMAL(5,4) CHECK (confidence BETWEEN 0 AND 1),
    reviewed_by_doctor      BOOLEAN NOT NULL DEFAULT FALSE,
    doctor_notes            TEXT,
    generated_at            TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    reviewed_at             TIMESTAMPTZ
);

CREATE INDEX idx_ia_recs_patient_tenant ON ia_recommendations(patient_id, clinical_center_id);
CREATE INDEX idx_ia_recs_unreviewed ON ia_recommendations(clinical_center_id, reviewed_by_doctor)
    WHERE reviewed_by_doctor = FALSE;

COMMENT ON TABLE ia_recommendations IS 'Append-only AI recommendations — only review fields updatable';
COMMENT ON COLUMN ia_recommendations.prompt_hash IS 'SHA-256 of the AI prompt — never store raw prompt with PHI';
COMMENT ON COLUMN ia_recommendations.reviewed_by_doctor IS 'MUST be TRUE before recommendation can influence clinical decisions';

-- =============================================================================
-- AUDIT LOGS (Append-Only, Partitioned by Month)
-- COMPLIANCE: HIPAA 45 CFR §164.312(b) — Audit controls
-- =============================================================================
CREATE TABLE audit_logs (
    id                  UUID NOT NULL DEFAULT gen_random_uuid(),
    user_id             UUID,
    clinical_center_id  UUID,
    action              VARCHAR(100) NOT NULL,
    entity_type         VARCHAR(50) NOT NULL,
    entity_id           VARCHAR(100),
    ip_hash             VARCHAR(64),  -- SHA-256 of client IP
    occurred_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    event_type          VARCHAR(30) NOT NULL DEFAULT 'CLINICAL'
                        CHECK (event_type IN ('CLINICAL', 'SECURITY_EVENT', 'ADMIN')),
    details             TEXT,
    PRIMARY KEY (id, occurred_at)
) PARTITION BY RANGE (occurred_at);

-- Create partitions for the next 12 months
-- (In production, add a scheduled job to create future partitions)
CREATE TABLE audit_logs_2026_01 PARTITION OF audit_logs
    FOR VALUES FROM ('2026-01-01') TO ('2026-02-01');
CREATE TABLE audit_logs_2026_02 PARTITION OF audit_logs
    FOR VALUES FROM ('2026-02-01') TO ('2026-03-01');
CREATE TABLE audit_logs_2026_03 PARTITION OF audit_logs
    FOR VALUES FROM ('2026-03-01') TO ('2026-04-01');
CREATE TABLE audit_logs_2026_04 PARTITION OF audit_logs
    FOR VALUES FROM ('2026-04-01') TO ('2026-05-01');
CREATE TABLE audit_logs_2026_05 PARTITION OF audit_logs
    FOR VALUES FROM ('2026-05-01') TO ('2026-06-01');
CREATE TABLE audit_logs_2026_06 PARTITION OF audit_logs
    FOR VALUES FROM ('2026-06-01') TO ('2026-07-01');
CREATE TABLE audit_logs_2026_07 PARTITION OF audit_logs
    FOR VALUES FROM ('2026-07-01') TO ('2026-08-01');
CREATE TABLE audit_logs_2026_08 PARTITION OF audit_logs
    FOR VALUES FROM ('2026-08-01') TO ('2026-09-01');
CREATE TABLE audit_logs_2026_09 PARTITION OF audit_logs
    FOR VALUES FROM ('2026-09-01') TO ('2026-10-01');
CREATE TABLE audit_logs_2026_10 PARTITION OF audit_logs
    FOR VALUES FROM ('2026-10-01') TO ('2026-11-01');
CREATE TABLE audit_logs_2026_11 PARTITION OF audit_logs
    FOR VALUES FROM ('2026-11-01') TO ('2026-12-01');
CREATE TABLE audit_logs_2026_12 PARTITION OF audit_logs
    FOR VALUES FROM ('2026-12-01') TO ('2027-01-01');

CREATE INDEX idx_audit_user ON audit_logs(user_id, occurred_at DESC);
CREATE INDEX idx_audit_tenant ON audit_logs(clinical_center_id, occurred_at DESC);
CREATE INDEX idx_audit_entity ON audit_logs(entity_type, entity_id, occurred_at DESC);

COMMENT ON TABLE audit_logs IS 'Append-only audit trail — protected by trigger against UPDATE/DELETE';

-- =============================================================================
-- TRIGGER: Prevent UPDATE/DELETE on append-only tables
-- COMPLIANCE: HIPAA — Audit logs must be immutable
-- =============================================================================
CREATE OR REPLACE FUNCTION prevent_modification()
RETURNS TRIGGER AS $$
BEGIN
    RAISE EXCEPTION 'Modifications to % are not permitted. This table is append-only.',
        TG_TABLE_NAME;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_audit_logs_no_update
    BEFORE UPDATE OR DELETE ON audit_logs
    FOR EACH ROW EXECUTE FUNCTION prevent_modification();

CREATE TRIGGER trg_clinical_records_no_delete
    BEFORE DELETE ON clinical_records
    FOR EACH ROW EXECUTE FUNCTION prevent_modification();

-- =============================================================================
-- TRIGGER: Auto-update updated_at timestamp
-- =============================================================================
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_patients_updated_at
    BEFORE UPDATE ON patients
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TRIGGER trg_surgeries_updated_at
    BEFORE UPDATE ON surgeries
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TRIGGER trg_appointments_updated_at
    BEFORE UPDATE ON appointments
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TRIGGER trg_users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- =============================================================================
-- FUNCTION: Get surgery capacity slots used for a date
-- =============================================================================
CREATE OR REPLACE FUNCTION get_surgery_capacity_for_date(
    p_clinical_center_id UUID,
    p_date DATE
) RETURNS INTEGER AS $$
    SELECT COALESCE(SUM(capacity_slot), 0)
    FROM surgeries
    WHERE clinical_center_id = p_clinical_center_id
      AND DATE(scheduled_at AT TIME ZONE 'UTC') = p_date
      AND status <> 'CANCELLED';
$$ LANGUAGE SQL STABLE;

COMMENT ON FUNCTION get_surgery_capacity_for_date IS
    'Returns total capacity slots used for a given date — used for scheduling validation';

-- =============================================================================
-- VIEW: Clinical Center KPIs (read-only, no PHI)
-- =============================================================================
CREATE VIEW v_center_kpis AS
SELECT
    cc.id AS clinical_center_id,
    cc.name AS center_name,
    COUNT(DISTINCT p.id) AS total_patients,
    COUNT(DISTINCT p.id) FILTER (WHERE p.lifecycle_stage = 'REGISTRATION') AS patients_in_registration,
    COUNT(DISTINCT p.id) FILTER (WHERE p.lifecycle_stage = 'CANDIDACY_EVALUATION') AS patients_in_evaluation,
    COUNT(DISTINCT p.id) FILTER (WHERE p.lifecycle_stage = 'PRE_OP_WORKUP') AS patients_in_preop,
    COUNT(DISTINCT p.id) FILTER (WHERE p.lifecycle_stage = 'SURGERY_SCHEDULED') AS patients_scheduled,
    COUNT(DISTINCT p.id) FILTER (WHERE p.lifecycle_stage = 'POST_OPERATIVE_FOLLOW_UP') AS patients_postop,
    COUNT(DISTINCT p.id) FILTER (WHERE p.lifecycle_stage = 'LONG_TERM_RETENTION') AS patients_retention,
    COUNT(DISTINCT s.id) FILTER (WHERE s.status = 'SCHEDULED') AS surgeries_upcoming,
    COUNT(DISTINCT s.id) FILTER (WHERE s.status = 'COMPLETED'
        AND s.scheduled_at >= NOW() - INTERVAL '30 days') AS surgeries_last_30_days,
    COUNT(DISTINCT ir.id) FILTER (WHERE ir.reviewed_by_doctor = FALSE) AS ai_recs_pending_review
FROM clinical_centers cc
LEFT JOIN patients p ON p.clinical_center_id = cc.id
LEFT JOIN surgeries s ON s.clinical_center_id = cc.id
LEFT JOIN ia_recommendations ir ON ir.clinical_center_id = cc.id
GROUP BY cc.id, cc.name;

COMMENT ON VIEW v_center_kpis IS 'KPI dashboard view — aggregate counts only, no PHI';

-- =============================================================================
-- ROW LEVEL SECURITY (Defense-in-depth for multi-tenancy)
-- COMPLIANCE: HIPAA — Defense-in-depth data access control
-- =============================================================================
ALTER TABLE patients ENABLE ROW LEVEL SECURITY;
ALTER TABLE clinical_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE surgeries ENABLE ROW LEVEL SECURITY;
ALTER TABLE appointments ENABLE ROW LEVEL SECURITY;
ALTER TABLE ia_recommendations ENABLE ROW LEVEL SECURITY;

-- RLS policies use current_setting() for the tenant context
-- The application sets this via SET LOCAL app.current_tenant = '...' at session start
CREATE POLICY patients_tenant_isolation ON patients
    USING (clinical_center_id = current_setting('app.current_tenant', TRUE)::UUID);

CREATE POLICY clinical_records_tenant_isolation ON clinical_records
    USING (clinical_center_id = current_setting('app.current_tenant', TRUE)::UUID);

CREATE POLICY surgeries_tenant_isolation ON surgeries
    USING (clinical_center_id = current_setting('app.current_tenant', TRUE)::UUID);

CREATE POLICY appointments_tenant_isolation ON appointments
    USING (clinical_center_id = current_setting('app.current_tenant', TRUE)::UUID);

CREATE POLICY ia_recs_tenant_isolation ON ia_recommendations
    USING (clinical_center_id = current_setting('app.current_tenant', TRUE)::UUID);
