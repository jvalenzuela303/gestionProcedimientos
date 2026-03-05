-- =============================================================================
-- Bariatric Platform — Seed Data for Development/Testing
-- WARNING: THIS FILE MUST NOT RUN IN PRODUCTION
-- =============================================================================

-- =============================================================================
-- CLINICAL CENTERS (Tenants)
-- =============================================================================
INSERT INTO clinical_centers (id, name, tax_id, time_zone, max_daily_surgeries, data_retention_months, is_active)
VALUES
    ('11111111-1111-1111-1111-111111111111', 'Centro Bariátrico Santiago SCL', 'CLB123456SCL', 'America/Santiago', 6, 84, TRUE),
    ('22222222-2222-2222-2222-222222222222', 'Clínica de Obesidad Concepción', 'CLO789012CCP', 'America/Santiago', 4, 84, TRUE),
    ('33333333-3333-3333-3333-333333333333', 'Hospital Bariátrico Viña del Mar', 'CLH345678VDM', 'America/Santiago', 5, 84, TRUE);

-- =============================================================================
-- USERS — BCrypt hash for 'Test1234!' (cost 10, verified with pgcrypto)
-- SECURITY: These are test-only passwords — NEVER use in production
-- Hash generated: SELECT crypt('Test1234!', gen_salt('bf', 10));
--   and verified: SELECT crypt('Test1234!', '<hash>') = '<hash>' => true
-- =============================================================================
INSERT INTO users (id, username, password_hash, is_active, is_locked)
VALUES
    -- ADMIN user for center 1
    ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
     'admin@bariatricscl.com',
     '$2a$10$at1IMbgUcg5pEMpjWlBg6.BwvAinxZvzCEvde8TIDxcOWl/IKedo6',
     TRUE, FALSE),

    -- DOCTOR users
    ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',
     'dr.garcia@bariatricscl.com',
     '$2a$10$at1IMbgUcg5pEMpjWlBg6.BwvAinxZvzCEvde8TIDxcOWl/IKedo6',
     TRUE, FALSE),

    ('cccccccc-cccc-cccc-cccc-cccccccccccc',
     'dr.martinez@bariatricscl.com',
     '$2a$10$at1IMbgUcg5pEMpjWlBg6.BwvAinxZvzCEvde8TIDxcOWl/IKedo6',
     TRUE, FALSE),

    -- DOCTOR user for center 2 (Concepción)
    ('dddddddd-dddd-dddd-dddd-dddddddddddd',
     'dr.lopez@clinicaccp.com',
     '$2a$10$at1IMbgUcg5pEMpjWlBg6.BwvAinxZvzCEvde8TIDxcOWl/IKedo6',
     TRUE, FALSE);

-- User roles
INSERT INTO user_roles (user_id, role)
VALUES
    ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'ADMIN'),
    ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'DOCTOR'),
    ('cccccccc-cccc-cccc-cccc-cccccccccccc', 'DOCTOR'),
    ('dddddddd-dddd-dddd-dddd-dddddddddddd', 'DOCTOR');

-- Doctor → Center Assignments
INSERT INTO doctor_center_assignments (doctor_id, clinical_center_id, is_active, assigned_by)
VALUES
    ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '11111111-1111-1111-1111-111111111111', TRUE, 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'),
    ('cccccccc-cccc-cccc-cccc-cccccccccccc', '11111111-1111-1111-1111-111111111111', TRUE, 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'),
    -- Dr. Garcia is also assigned to center 2 (multi-center scenario)
    ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '22222222-2222-2222-2222-222222222222', TRUE, 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'),
    ('dddddddd-dddd-dddd-dddd-dddddddddddd', '22222222-2222-2222-2222-222222222222', TRUE, 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa');

-- =============================================================================
-- SAMPLE PATIENTS (tokenized PII — test tokens only)
-- NOTE: In dev, the TokenizationAdapter stores tkn_ prefix + UUID
-- =============================================================================
INSERT INTO patients (
    id, clinical_center_id,
    name_token, date_of_birth_token, phone_token, email_token, national_id_token,
    weight_kg, height_cm,
    comorbidity_codes,
    candidacy_status, candidacy_pending_items,
    lifecycle_stage,
    consent_at, consent_ip_hash, consent_document_version, consent_esignature_hash,
    consent_ai_training, consent_research,
    created_by
) VALUES
    -- Patient 1: BMI >= 40, absolute candidacy (PENDING — needs workup)
    (
        'p1111111-1111-1111-1111-111111111111',
        '11111111-1111-1111-1111-111111111111',
        'tkn_name_test001', 'tkn_dob_test001', 'tkn_phone_test001', 'tkn_email_test001', 'tkn_natid_test001',
        120.0, 165.0,
        'I10,G47.33',  -- HTA + OSA
        'PENDING',
        'Cardiologist evaluation||Anesthesiologist assessment||Psychological evaluation||Nutritionist evaluation||Upper GI endoscopy||Polysomnography||Echocardiogram',
        'CANDIDACY_EVALUATION',
        NOW() - INTERVAL '2 days',
        'a665a45920422f9d417e4867efdc4fb8a04a1f3fff1fa07e998e86f7f7a27ae3',
        'v1.0-bariatric-consent-es',
        'b14a7b8059d9c055954c92674ce60032a986872b6af2b75b45bf1e83cf80f9',
        FALSE, FALSE,
        'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb'
    ),

    -- Patient 2: BMI 36 with T2DM + HTA (PENDING borderline range)
    (
        'p2222222-2222-2222-2222-222222222222',
        '11111111-1111-1111-1111-111111111111',
        'tkn_name_test002', 'tkn_dob_test002', 'tkn_phone_test002', 'tkn_email_test002', 'tkn_natid_test002',
        98.0, 165.0,
        'E11,I10',  -- T2DM + HTA
        'PENDING',
        'Cardiologist evaluation||Anesthesiologist assessment||Psychological evaluation||HbA1c target check||Endocrinology clearance',
        'CANDIDACY_EVALUATION',
        NOW() - INTERVAL '1 day',
        'a665a45920422f9d417e4867efdc4fb8a04a1f3fff1fa07e998e86f7f7a27ae3',
        'v1.0-bariatric-consent-es',
        'b14a7b8059d9c055954c92674ce60032a986872b6af2b75b45bf1e83cf80f9',
        TRUE, FALSE,
        'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb'
    ),

    -- Patient 3: BMI 28 (below threshold — NotEligible)
    (
        'p3333333-3333-3333-3333-333333333333',
        '11111111-1111-1111-1111-111111111111',
        'tkn_name_test003', 'tkn_dob_test003', 'tkn_phone_test003', 'tkn_email_test003', 'tkn_natid_test003',
        75.0, 163.0,
        NULL,
        'NOT_ELIGIBLE',
        NULL,
        'REGISTRATION',
        NOW(),
        'a665a45920422f9d417e4867efdc4fb8a04a1f3fff1fa07e998e86f7f7a27ae3',
        'v1.0-bariatric-consent-es',
        'b14a7b8059d9c055954c92674ce60032a986872b6af2b75b45bf1e83cf80f9',
        FALSE, FALSE,
        'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb'
    ),

    -- Patient 4: in center 2 (MTY) — multi-tenancy test
    (
        'p4444444-4444-4444-4444-444444444444',
        '22222222-2222-2222-2222-222222222222',
        'tkn_name_mty001', 'tkn_dob_mty001', 'tkn_phone_mty001', 'tkn_email_mty001', 'tkn_natid_mty001',
        145.0, 170.0,
        'I10,E11,K75.81',  -- HTA + T2DM + NASH
        'PENDING',
        'Full pre-op workup pending',
        'PRE_OP_WORKUP',
        NOW() - INTERVAL '5 days',
        'a665a45920422f9d417e4867efdc4fb8a04a1f3fff1fa07e998e86f7f7a27ae3',
        'v1.0-bariatric-consent-es',
        'b14a7b8059d9c055954c92674ce60032a986872b6af2b75b45bf1e83cf80f9',
        FALSE, TRUE,
        'dddddddd-dddd-dddd-dddd-dddddddddddd'
    );
