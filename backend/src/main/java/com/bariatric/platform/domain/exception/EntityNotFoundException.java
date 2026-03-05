package com.bariatric.platform.domain.exception;

/**
 * Thrown when a requested clinical entity cannot be found in the system,
 * either because it does not exist or because the requesting user's tenant
 * does not have access to it.
 *
 * <p>SECURITY NOTE: This exception intentionally does not distinguish between
 * "does not exist" and "exists but belongs to another tenant" to prevent
 * information leakage about other tenants' data through error responses.
 *
 * // SECURITY: Message must not expose whether entity exists in another tenant
 * // COMPLIANCE: GDPR Art. 5(1)(f) - Confidentiality and integrity of data
 */
public class EntityNotFoundException extends RuntimeException {

    private final String entityType;
    private final String entityId;

    /**
     * Creates an EntityNotFoundException for a missing clinical entity.
     *
     * @param entityType the type of entity (e.g., "Patient", "Surgery") — no PHI
     * @param entityId   the identifier of the entity — must be a synthetic ID, not PHI
     */
    public EntityNotFoundException(String entityType, String entityId) {
        super(String.format("%s not found: %s", entityType, entityId));
        this.entityType = entityType;
        this.entityId = entityId;
    }

    /**
     * Returns the type of entity that was not found.
     *
     * @return the entity type name
     */
    public String getEntityType() {
        return entityType;
    }

    /**
     * Returns the identifier of the entity that was not found.
     * This is always a synthetic UUID, never PHI.
     *
     * @return the entity identifier string
     */
    public String getEntityId() {
        return entityId;
    }
}
