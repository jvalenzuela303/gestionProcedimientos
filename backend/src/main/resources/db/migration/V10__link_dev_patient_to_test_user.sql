-- =============================================================================
-- V10 — Link dev test patient to test patient user account
-- WARNING: DEV ONLY — must never run in production
--
-- Context:
--   V6 created the user account 'paciente.test@bariatricscl.com' (role PATIENT)
--   but did not link it to any patient record.
--   Without this link, GET /api/v1/patients/me always throws EntityNotFoundException,
--   causing the Flutter app to redirect to the registration screen on every login.
--
-- This migration links Patient 1 (center SCL, BMI >= 40, PENDING candidacy)
-- to the test patient user, so the app can find the profile immediately after login.
-- =============================================================================

-- NOTE: The original UUID 'p1111111-...' had an invalid 'p' prefix.
-- Fixed to '11111111-...' — this UPDATE is a no-op if no matching patient exists (safe).
UPDATE patients
SET user_id = 'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee'
WHERE id = '11111111-1111-1111-1111-111111111111'
  AND user_id IS NULL;
