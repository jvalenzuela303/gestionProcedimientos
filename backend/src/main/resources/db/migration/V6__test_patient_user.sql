-- =============================================================================
-- V6 — Usuario paciente de prueba para desarrollo
-- Contraseña: Test1234!  (BCrypt cost 10)
-- =============================================================================

INSERT INTO users (id, username, password_hash, is_active, is_locked)
VALUES (
    'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee',
    'paciente.test@bariatricscl.com',
    '$2a$10$at1IMbgUcg5pEMpjWlBg6.BwvAinxZvzCEvde8TIDxcOWl/IKedo6',
    TRUE,
    FALSE
)
ON CONFLICT (id) DO NOTHING;

INSERT INTO user_roles (user_id, role)
VALUES ('eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee', 'PATIENT')
ON CONFLICT DO NOTHING;
