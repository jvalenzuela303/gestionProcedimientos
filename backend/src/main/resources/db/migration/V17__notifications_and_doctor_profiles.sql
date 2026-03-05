-- =============================================================================
-- V17: Notifications table + Doctor profile columns
--
-- COMPLIANCE: HIPAA - notifications contain no PHI, only reference IDs + titles
-- SECURITY: RLS applied — queries filter by app.current_tenant setting
-- =============================================================================

-- 1. Notifications table
CREATE TABLE IF NOT EXISTS notifications (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    clinical_center_id  UUID NOT NULL REFERENCES clinical_centers(id),
    title               VARCHAR(200) NOT NULL,
    body                TEXT NOT NULL,
    notification_type   VARCHAR(50) NOT NULL
        CHECK (notification_type IN (
            'SURGERY_SCHEDULED','SURGERY_CANCELLED','SURGERY_UPDATED',
            'APPOINTMENT_SCHEDULED','APPOINTMENT_CANCELLED',
            'WORKUP_CONFIRMED','LIFECYCLE_CHANGED','GENERAL'
        )),
    reference_id        UUID,
    reference_type      VARCHAR(30) CHECK (reference_type IN ('SURGERY','APPOINTMENT','PATIENT')),
    is_read             BOOLEAN NOT NULL DEFAULT FALSE,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_notifications_user
    ON notifications(user_id, is_read, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_notifications_center
    ON notifications(clinical_center_id, created_at DESC);

ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

CREATE POLICY notifications_tenant ON notifications
    USING (clinical_center_id = current_setting('app.current_tenant', TRUE)::UUID);

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE notifications TO bariatric_app;

-- 2. Extend users with doctor-specific profile columns
--    These are set by admin when creating/updating doctor accounts.
ALTER TABLE users ADD COLUMN IF NOT EXISTS display_name VARCHAR(150);
ALTER TABLE users ADD COLUMN IF NOT EXISTS specialty   VARCHAR(100);
ALTER TABLE users ADD COLUMN IF NOT EXISTS email       VARCHAR(254);

-- Backfill email and display_name from username for existing rows
UPDATE users SET email = username WHERE email IS NULL;
UPDATE users SET display_name = username WHERE display_name IS NULL;
