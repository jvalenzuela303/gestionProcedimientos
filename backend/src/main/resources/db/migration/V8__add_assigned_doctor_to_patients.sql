-- V8: assigned_doctor_id column added to patients table.
-- DDL applied manually by bariatric_admin (Flyway runs as bariatric_app which lacks ALTER TABLE ownership).
-- Column: assigned_doctor_id UUID NULL REFERENCES users(id)
SELECT 1;
