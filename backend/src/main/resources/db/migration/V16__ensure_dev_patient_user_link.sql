-- =============================================================================
-- V16 — Ensure dev test patient has user_id correctly linked
--
-- Context:
--   Between V15 (seed insert) and the PatientEntity fix that added
--   `@Column(name = "user_id", updatable = false)`, backend save() calls
--   could overwrite user_id to NULL on the dev test patient. This migration
--   restores the link idempotently.
--
--   Safe to run on a fresh DB (will be a no-op because V15 already sets
--   user_id correctly) and on a stale DB (will restore the lost link).
-- =============================================================================

-- Restore user_id for the dev test patient if it was reset to NULL.
-- With updatable=false now on PatientEntity, this will not happen again,
-- but we include this migration to handle any existing deployments.
UPDATE patients
SET user_id = 'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee'
WHERE id    = '11111111-1111-1111-1111-111111111111'
  AND user_id IS NULL;

-- Add unique constraint on (user_id, clinical_center_id) to prevent
-- multiple patients from being linked to the same user account within
-- the same clinical center. The PATIENT role self-registration relies
-- on GET /patients/me returning exactly one result.
--
-- Partial index (WHERE user_id IS NOT NULL) avoids conflict between
-- patients registered by doctors that haven't been claimed yet.
CREATE UNIQUE INDEX IF NOT EXISTS uq_patients_user_tenant
    ON patients (user_id, clinical_center_id)
    WHERE user_id IS NOT NULL;
