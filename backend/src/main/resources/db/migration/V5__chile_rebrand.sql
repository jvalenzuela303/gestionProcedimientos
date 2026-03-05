-- =============================================================================
-- V3 — Chile rebrand: actualiza seed data existente de México → Chile
-- Convierte centros, emails y zonas horarias al contexto chileno.
-- =============================================================================

-- Centros clínicos
UPDATE clinical_centers SET
    name      = 'Centro Bariátrico Santiago SCL',
    tax_id    = 'CLB123456SCL',
    time_zone = 'America/Santiago'
WHERE id = '11111111-1111-1111-1111-111111111111';

UPDATE clinical_centers SET
    name      = 'Clínica de Obesidad Concepción',
    tax_id    = 'CLO789012CCP',
    time_zone = 'America/Santiago'
WHERE id = '22222222-2222-2222-2222-222222222222';

UPDATE clinical_centers SET
    name      = 'Hospital Bariátrico Viña del Mar',
    tax_id    = 'CLH345678VDM',
    time_zone = 'America/Santiago'
WHERE id = '33333333-3333-3333-3333-333333333333';

-- Usuarios: renombrar emails
UPDATE users SET username = 'admin@bariatricscl.com'     WHERE username = 'admin@bariatriccdmx.com';
UPDATE users SET username = 'dr.garcia@bariatricscl.com'  WHERE username = 'dr.garcia@bariatriccdmx.com';
UPDATE users SET username = 'dr.martinez@bariatricscl.com' WHERE username = 'dr.martinez@bariatriccdmx.com';
UPDATE users SET username = 'dr.lopez@clinicaccp.com'     WHERE username = 'dr.lopez@clinicamty.com';
