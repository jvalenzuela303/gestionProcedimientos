-- =============================================================================
-- V15 — Seed DEV test patient record
-- WARNING: DEV ONLY — must never run in production
--
-- Context:
--   V2 (pre-baseline seed data) contained invalid UUID 'p1111111-...' which
--   caused the INSERT to fail silently. V2 is before the Flyway baseline (V4)
--   and cannot be re-run, so the patients table remained empty.
--   V10 tried to link this patient to the test user but was a no-op.
--
-- This migration inserts the canonical dev test patient and links it to
-- paciente.test@bariatricscl.com (eeeeeeee-...) with assigned doctor dr.garcia.
--
-- Patient profile:
--   - Centro Bariátrico Santiago SCL (tenant 11111111-...)
--   - BMI = 44.4 (weight 120kg / height 164cm) — meets IFSO criteria (>= 40)
--   - Lifecycle: CANDIDACY_EVALUATION — has a clinical record to review
--   - Candidacy: PENDING (awaiting full evaluation)
-- =============================================================================

INSERT INTO patients (
    id,
    clinical_center_id,
    name_token,
    date_of_birth_token,
    phone_token,
    email_token,
    national_id_token,
    address_token,
    weight_kg,
    height_cm,
    comorbidity_codes,
    candidacy_status,
    candidacy_reason,
    candidacy_pending_items,
    lifecycle_stage,
    consent_at,
    consent_ip_hash,
    consent_document_version,
    consent_esignature_hash,
    consent_ai_training,
    consent_research,
    created_by,
    assigned_doctor_id,
    user_id
)
VALUES (
    '11111111-1111-1111-1111-111111111111',
    '11111111-1111-1111-1111-111111111111',   -- Centro Bariátrico Santiago SCL
    'HMAC_dev_paciente_test',                  -- tokenized name
    'HMAC_dev_1985_01_15',                     -- tokenized dob
    'HMAC_dev_+56912345678',                   -- tokenized phone
    'HMAC_dev_paciente_test_bariatricscl_com', -- tokenized email
    'HMAC_dev_12345678_9',                     -- tokenized RUT
    'HMAC_dev_av_providencia_1234_santiago',   -- tokenized address
    120.00,                                    -- weight kg
    164.00,                                    -- height cm (BMI ~44.6)
    'E11,I10',                                 -- T2DM + Hypertension
    'PENDING',
    'Paciente con IMC >= 40 y comorbilidades. Evaluación en curso.',
    'Evaluación psicológica,Evaluación nutricional',
    'CANDIDACY_EVALUATION',
    NOW(),
    'sha256_dev_consent_ip_hash',
    '1.0',
    'sha256_dev_esignature_hash',
    TRUE,
    FALSE,
    'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',  -- created_by admin
    'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',  -- assigned dr.garcia
    'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee'  -- paciente.test@bariatricscl.com
)
ON CONFLICT (id) DO NOTHING;

-- Seed an initial points event so the gamification dashboard shows data
INSERT INTO points_program (
    event_id,
    patient_id,
    clinical_center_id,
    event_type,
    points_awarded,
    total_points_after,
    tier_before,
    tier_after,
    tier_advanced,
    awarded_at,
    awarded_by
)
VALUES (
    'f1f1f1f1-f1f1-f1f1-f1f1-f1f1f1f1f1f1',
    '11111111-1111-1111-1111-111111111111',
    '11111111-1111-1111-1111-111111111111',
    'CHECK_IN',
    50,
    50,
    'BRONCE',
    'BRONCE',
    FALSE,
    NOW(),
    'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'   -- admin
)
ON CONFLICT (event_id) DO NOTHING;
