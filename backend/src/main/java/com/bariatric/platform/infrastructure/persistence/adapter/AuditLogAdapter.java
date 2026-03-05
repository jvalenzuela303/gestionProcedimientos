package com.bariatric.platform.infrastructure.persistence.adapter;

import com.bariatric.platform.domain.port.out.AuditLogPort;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

import java.time.Instant;
import java.util.UUID;

/**
 * Infrastructure adapter for writing immutable audit log entries to the PostgreSQL
 * {@code audit_logs} table.
 *
 * <p>Uses raw JdbcTemplate (not JPA) for audit log writes to avoid Hibernate overhead
 * and to ensure that audit entries are written even if the main entity save fails
 * (e.g., we can log attempted but failed operations).
 *
 * <p>The {@code audit_logs} table is partitioned by month for performance and has a
 * PostgreSQL trigger that prevents UPDATE and DELETE operations.
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.312(b) - Audit controls: hardware, software, procedural
 * // COMPLIANCE: GDPR Art. 5(2) - Accountability: maintain records of processing activities
 */
@Component
public class AuditLogAdapter implements AuditLogPort {

    private static final Logger log = LoggerFactory.getLogger(AuditLogAdapter.class);

    private final JdbcTemplate jdbcTemplate;

    public AuditLogAdapter(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    @Override
    public void log(UUID userId, UUID tenantId, String action,
                    String entityType, String entityId,
                    String ipHash, Instant timestamp) {
        // COMPLIANCE: HIPAA - Write to append-only audit_logs table
        // SECURITY: entityId is always a synthetic UUID — never PHI
        try {
            jdbcTemplate.update(
                    """
                    INSERT INTO audit_logs
                        (id, user_id, clinical_center_id, action, entity_type, entity_id, ip_hash, occurred_at, event_type)
                    VALUES
                        (?, ?, ?, ?, ?, ?, ?, ?, 'CLINICAL')
                    """,
                    UUID.randomUUID(),
                    userId,
                    tenantId,
                    action,
                    entityType,
                    entityId,
                    ipHash,
                    timestamp
            );
        } catch (Exception e) {
            // Audit log failures must be logged but MUST NOT propagate to fail the main operation
            // The audit failure itself is logged at ERROR for monitoring alerts
            log.error("AUDIT LOG FAILURE — action={}, entityType={}, entityId={}: {}",
                    action, entityType, entityId, e.getMessage());
        }
    }

    @Override
    public void logSecurityEvent(UUID userId, UUID tenantId, String eventType,
                                  String details, String ipHash, Instant timestamp) {
        // SECURITY: Security events are critical for incident response
        try {
            jdbcTemplate.update(
                    """
                    INSERT INTO audit_logs
                        (id, user_id, clinical_center_id, action, entity_type, entity_id, ip_hash, occurred_at, event_type, details)
                    VALUES
                        (?, ?, ?, ?, 'SECURITY', ?, ?, ?, 'SECURITY_EVENT', ?)
                    """,
                    UUID.randomUUID(),
                    userId,
                    tenantId,
                    eventType,
                    eventType,
                    ipHash,
                    timestamp,
                    details
            );
        } catch (Exception e) {
            // SECURITY: Failed security event audit — alert immediately
            log.error("SECURITY AUDIT LOG FAILURE — eventType={}, userId={}: {}",
                    eventType, userId, e.getMessage());
        }
    }
}
