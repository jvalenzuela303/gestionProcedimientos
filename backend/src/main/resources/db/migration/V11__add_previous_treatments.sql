-- =============================================================================
-- V11 — Add previous_treatments_text column to patients table
--
-- Context:
--   Adds a pipe-separated text column to store the list of previous weight-loss
--   treatments attempted by the patient (e.g. "Dieta hipocalórica||Orlistat 1 año").
--   Per IFSO 2022, documented evidence of failed conservative treatment supports
--   surgical candidacy, particularly in the BMI 35-40 range.
--   This data is also used to enrich the Llama 3 candidacy evaluation prompt.
--
-- // NON-PHI: Treatment names are clinical category labels, not personal identifiers.
-- =============================================================================

ALTER TABLE patients
    ADD COLUMN IF NOT EXISTS previous_treatments_text TEXT DEFAULT NULL;

COMMENT ON COLUMN patients.previous_treatments_text
    IS 'Pipe-separated (||) list of previous weight-loss treatments. Non-PHI clinical data. Added V11.';
