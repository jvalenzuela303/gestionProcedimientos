package com.bariatric.platform.domain.model.patient;

import java.time.Instant;
import java.util.UUID;

/**
 * Immutable audit metadata attached to all patient-related domain entities.
 *
 * <p>Tracking creation and modification metadata is mandatory under:
 * <ul>
 *   <li>HIPAA 45 CFR §164.312(b) — Audit controls: record activity on PHI</li>
 *   <li>GDPR Art. 5(2) — Accountability principle: demonstrate compliance</li>
 *   <li>NOM-004-SSA3-2012 — Clinical record integrity requirements</li>
 * </ul>
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.312(b) - Audit trail for all PHI access and modification
 */
public record AuditMetadata(

        /** Timestamp when the entity was first created, in UTC. */
        Instant createdAt,

        /** Timestamp of the most recent modification, in UTC. */
        Instant updatedAt,

        /** UUID of the user (doctor, admin, or system) who created the entity. */
        UUID createdBy,

        /** UUID of the user who performed the most recent modification. */
        UUID updatedBy

) {

    /**
     * Canonical constructor with validation.
     */
    public AuditMetadata {
        if (createdAt == null) {
            throw new IllegalArgumentException("createdAt must not be null");
        }
        if (createdBy == null) {
            throw new IllegalArgumentException("createdBy must not be null");
        }
        // updatedAt and updatedBy may be null for freshly created entities
    }

    /**
     * Factory method for creating the initial audit metadata at entity creation time.
     *
     * @param createdByUserId UUID of the authenticated user performing the creation
     * @return AuditMetadata with createdAt = now, no updatedAt/updatedBy
     */
    public static AuditMetadata created(UUID createdByUserId) {
        return new AuditMetadata(Instant.now(), null, createdByUserId, null);
    }

    /**
     * Returns new AuditMetadata reflecting an update operation,
     * preserving the original creation metadata.
     *
     * @param updatedByUserId UUID of the authenticated user performing the update
     * @return a new AuditMetadata instance with updatedAt = now
     */
    public AuditMetadata updated(UUID updatedByUserId) {
        return new AuditMetadata(this.createdAt, Instant.now(), this.createdBy, updatedByUserId);
    }
}
