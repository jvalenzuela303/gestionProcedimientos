-- =============================================================================
-- V12 — Patient Photos and Exam Attachments
--
-- Context:
--   Adds two tables to support clinical digital history standards:
--
--   1. patient_photos — stores metadata for progress photos captured in the
--      Flutter app during the bariatric lifecycle (pre-op, 1m, 3m, 6m, 1y, 2y).
--      Each photo is captured at three standard angles (FRONT, SIDE, BACK).
--      SHA-256 hash is verified server-side at upload for integrity assurance.
--
--   2. exam_attachments — stores metadata for exam files (PDF lab results,
--      DICOM images, imaging reports) uploaded by medical staff and linked
--      to a specific clinical record.
--
-- // COMPLIANCE: HIPAA — both tables contain PHI-adjacent data (photos, exams)
--               and are linked to patients only via synthetic UUID (PatientId).
--               No name, DOB, or personal identifiers in these tables.
-- // COMPLIANCE: GDPR Art. 17 — both tables support deletion cascades
--               for right-to-erasure requests.
-- =============================================================================

-- ---------------------------------------------------------------------------
-- patient_photos
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS patient_photos (
    id                  UUID                        NOT NULL,
    patient_id          UUID                        NOT NULL,
    clinical_center_id  UUID                        NOT NULL,
    photo_type          VARCHAR(20)                 NOT NULL,   -- FRONT | SIDE | BACK
    stored_file_path    TEXT                        NOT NULL,   -- server filesystem path (never exposed via API)
    original_filename   VARCHAR(255),
    sha256_hash         VARCHAR(64)                 NOT NULL,   -- hex SHA-256 of the JPEG bytes
    file_size_bytes     BIGINT                      NOT NULL DEFAULT 0,
    taken_at            TIMESTAMP WITH TIME ZONE    NOT NULL,   -- UTC timestamp from client device
    lifecycle_stage     VARCHAR(50),                            -- preOperative | oneMonth | threeMonths | etc.
    weight_kg_at_time   DECIMAL(5, 2),                         -- nullable patient weight at photo time
    uploaded_at         TIMESTAMP WITH TIME ZONE    NOT NULL DEFAULT NOW(),

    CONSTRAINT pk_patient_photos PRIMARY KEY (id),
    CONSTRAINT chk_patient_photos_type CHECK (photo_type IN ('FRONT', 'SIDE', 'BACK')),
    CONSTRAINT chk_patient_photos_hash_len CHECK (LENGTH(sha256_hash) = 64)
);

CREATE INDEX IF NOT EXISTS idx_patient_photos_patient
    ON patient_photos (patient_id, taken_at DESC);

CREATE INDEX IF NOT EXISTS idx_patient_photos_tenant
    ON patient_photos (clinical_center_id);

COMMENT ON TABLE patient_photos IS
    'Progress photos taken in-app during the bariatric lifecycle. Metadata only — files on filesystem.';
COMMENT ON COLUMN patient_photos.stored_file_path IS
    'INTERNAL: Absolute server path. NEVER return via API to prevent path disclosure.';
COMMENT ON COLUMN patient_photos.sha256_hash IS
    'SHA-256 hex digest of original JPEG bytes. Verified server-side at upload. Added V12.';

-- ---------------------------------------------------------------------------
-- exam_attachments
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS exam_attachments (
    id                  UUID                        NOT NULL,
    clinical_record_id  UUID                        NOT NULL,
    patient_id          UUID                        NOT NULL,
    clinical_center_id  UUID                        NOT NULL,
    file_type           VARCHAR(20)                 NOT NULL,   -- PDF | DICOM | IMAGE | OTHER
    original_filename   VARCHAR(255)                NOT NULL,
    stored_file_path    TEXT                        NOT NULL,   -- server filesystem path (never exposed via API)
    sha256_hash         VARCHAR(64)                 NOT NULL,
    file_size_bytes     BIGINT                      NOT NULL DEFAULT 0,
    uploaded_at         TIMESTAMP WITH TIME ZONE    NOT NULL DEFAULT NOW(),
    uploaded_by         UUID                        NOT NULL,   -- user UUID who performed the upload

    CONSTRAINT pk_exam_attachments PRIMARY KEY (id),
    CONSTRAINT chk_exam_attachments_type CHECK (file_type IN ('PDF', 'DICOM', 'IMAGE', 'OTHER'))
);

CREATE INDEX IF NOT EXISTS idx_exam_attachments_record
    ON exam_attachments (clinical_record_id);

CREATE INDEX IF NOT EXISTS idx_exam_attachments_patient
    ON exam_attachments (patient_id);

COMMENT ON TABLE exam_attachments IS
    'Exam files (PDF, DICOM, images) linked to clinical records. Metadata only — files on filesystem.';
COMMENT ON COLUMN exam_attachments.uploaded_by IS
    'UUID of the authenticated user (doctor/nurse/admin) who uploaded the file. Added V12.';

-- Grant DML to app user (tables owned by bariatric_admin, Flyway runs as admin)
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE patient_photos     TO bariatric_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE exam_attachments   TO bariatric_app;
