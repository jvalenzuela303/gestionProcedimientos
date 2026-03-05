package com.bariatric.platform.domain.port.out;

import java.time.Instant;
import java.util.UUID;

/**
 * Output port for writing immutable audit log entries.
 *
 * <p>Audit logging is a HIPAA and GDPR mandatory control. Every write operation
 * on PHI-adjacent entities must produce an audit log entry that captures:
 * who performed the action, on what entity, from which source, and when.
 *
 * <p>The audit log is append-only: entries are never updated or deleted.
 * Data retention is enforced by periodic archival, not deletion.
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.312(b) - Audit controls: record and examine activity
 * // COMPLIANCE: GDPR Art. 5(2) - Accountability: demonstrate compliance with processing
 */
public interface AuditLogPort {

    /**
     * Records a clinical or administrative action in the immutable audit log.
     *
     * @param userId      the authenticated user who performed the action (never null)
     * @param tenantId    the clinical center in whose context the action occurred (never null)
     * @param action      the action performed (e.g., "CREATE_PATIENT", "UPDATE_SURGERY_STATUS")
     * @param entityType  the type of entity affected (e.g., "Patient", "Surgery")
     * @param entityId    the synthetic (non-PHI) identifier of the affected entity
     * @param ipHash      SHA-256 hash of the client IP address — never raw IP
     * @param timestamp   the exact moment the action was performed in UTC
     */
    void log(UUID userId, UUID tenantId, String action,
             String entityType, String entityId,
             String ipHash, Instant timestamp);

    /**
     * Records a security event (authentication, authorization failure, etc.)
     * in the audit log with a SECURITY_EVENT entity type.
     *
     * @param userId     the user involved (may be null for unauthenticated events)
     * @param tenantId   the tenant context (may be null for pre-authentication events)
     * @param eventType  the type of security event (e.g., "TOKEN_REUSE_DETECTED", "LOGIN_FAILURE")
     * @param details    additional event details — must NOT contain PHI
     * @param ipHash     SHA-256 hash of the client IP address
     * @param timestamp  the exact moment of the security event
     */
    void logSecurityEvent(UUID userId, UUID tenantId, String eventType,
                          String details, String ipHash, Instant timestamp);
}
