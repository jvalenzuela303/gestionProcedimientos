package com.bariatric.platform.domain.model.shared;

import java.util.UUID;

/**
 * Strongly-typed tenant identifier representing a ClinicalCenter in the
 * multi-tenant bariatric platform.
 *
 * <p>Every tenant-scoped operation must carry a TenantId to prevent data leakage
 * across clinical centers. This is the primary isolation boundary in the system.
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.308(a)(4) - Information access management:
 * //   TenantId enforces that each clinical center can only access its own patient data.
 */
public record TenantId(UUID value) {

    /**
     * Canonical constructor — validates that the UUID is not null.
     */
    public TenantId {
        if (value == null) {
            throw new IllegalArgumentException("TenantId value must not be null");
        }
    }

    /**
     * Factory method to generate a new random TenantId (for clinical center creation).
     *
     * @return a new TenantId backed by a random UUID
     */
    public static TenantId generate() {
        return new TenantId(UUID.randomUUID());
    }

    /**
     * Reconstruct a TenantId from a persisted UUID string (e.g., from JWT claim {@code tenant_id}).
     *
     * @param value the UUID string representation
     * @return a TenantId instance
     */
    public static TenantId of(String value) {
        return new TenantId(UUID.fromString(value));
    }

    /**
     * Reconstruct a TenantId from a persisted UUID.
     *
     * @param value the UUID
     * @return a TenantId instance
     */
    public static TenantId of(UUID value) {
        return new TenantId(value);
    }

    @Override
    public String toString() {
        return value.toString();
    }
}
