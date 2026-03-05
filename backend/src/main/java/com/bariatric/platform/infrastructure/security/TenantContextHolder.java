package com.bariatric.platform.infrastructure.security;

import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.exception.TenantAccessViolationException;

/**
 * ThreadLocal-based holder for the current request's tenant context.
 *
 * <p>Populated by the {@link TenantContextFilter} from the JWT claim {@code tenant_id}
 * at the start of every authenticated request. Cleared at the end of the request to
 * prevent memory leaks in thread pool environments.
 *
 * <p>Usage in use cases:
 * <pre>
 * TenantId tenantId = TenantContextHolder.requireCurrentTenant();
 * </pre>
 *
 * // SECURITY: ThreadLocal is cleared in finally block by TenantContextFilter
 * //   to prevent tenant context bleed between requests in a thread pool
 * // COMPLIANCE: HIPAA - Tenant isolation is enforced at every layer via this holder
 */
public final class TenantContextHolder {

    // SECURITY: InheritableThreadLocal is intentionally NOT used to prevent
    // child thread inheritance of tenant context in async operations
    private static final ThreadLocal<TenantId> CURRENT_TENANT = new ThreadLocal<>();

    private TenantContextHolder() {
        // Utility class — prevent instantiation
    }

    /**
     * Sets the current tenant for this thread, typically from the JWT claim.
     *
     * @param tenantId the tenant extracted from the authenticated JWT token
     */
    public static void setCurrentTenant(TenantId tenantId) {
        CURRENT_TENANT.set(tenantId);
    }

    /**
     * Returns the current tenant ID if one is set, or empty if not in an
     * authenticated request context.
     *
     * @return the current TenantId, or null if not set
     */
    public static TenantId getCurrentTenant() {
        return CURRENT_TENANT.get();
    }

    /**
     * Returns the current tenant ID, throwing if not set.
     * Use this in use cases where tenant context is mandatory.
     *
     * @return the current TenantId
     * @throws IllegalStateException if no tenant context is set
     */
    public static TenantId requireCurrentTenant() {
        TenantId tenant = CURRENT_TENANT.get();
        if (tenant == null) {
            throw new IllegalStateException(
                    "No tenant context available — this operation requires an authenticated request");
        }
        return tenant;
    }

    /**
     * Verifies that the requesting user's tenant matches the expected tenant.
     * Throws TenantAccessViolationException if they differ, which is logged as a
     * security event.
     *
     * @param expectedTenant   the tenant that owns the resource being accessed
     * @param requestingUserId the authenticated user's ID (for audit)
     * @throws TenantAccessViolationException if tenants don't match
     */
    public static void assertTenantAccess(TenantId expectedTenant, String requestingUserId) {
        TenantId currentTenant = requireCurrentTenant();
        if (!currentTenant.equals(expectedTenant)) {
            // SECURITY: Log the violation attempt before throwing
            throw new TenantAccessViolationException(
                    requestingUserId,
                    currentTenant.toString(),
                    expectedTenant.toString()
            );
        }
    }

    /**
     * Clears the current tenant context from this thread.
     * Must be called in a finally block at the end of each request
     * to prevent context bleed in thread pools.
     */
    public static void clear() {
        CURRENT_TENANT.remove();
    }
}
