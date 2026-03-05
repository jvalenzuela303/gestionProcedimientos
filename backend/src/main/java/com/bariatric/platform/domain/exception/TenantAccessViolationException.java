package com.bariatric.platform.domain.exception;

/**
 * Thrown when an authenticated user attempts to access data belonging to a different
 * clinical center (tenant) than their JWT claim {@code tenant_id} specifies.
 *
 * <p>This is the primary data isolation exception. It indicates either a programming
 * error (missing tenant filter in a query) or a potential unauthorized access attempt.
 * All occurrences MUST be logged at WARN level with the requesting user ID and
 * attempted tenant ID for security audit purposes.
 *
 * // SECURITY: Any occurrence of this exception should trigger a security alert
 * // COMPLIANCE: HIPAA 45 CFR §164.308(a)(1)(ii)(D) - Information system activity review
 */
public class TenantAccessViolationException extends RuntimeException {

    private final String requestingTenantId;
    private final String targetTenantId;
    private final String requestingUserId;

    /**
     * Creates a TenantAccessViolationException capturing the full cross-tenant access context.
     *
     * @param requestingUserId   the authenticated user attempting the cross-tenant access
     * @param requestingTenantId the tenant from the user's JWT claim
     * @param targetTenantId     the tenant of the resource being accessed
     */
    public TenantAccessViolationException(String requestingUserId,
                                           String requestingTenantId,
                                           String targetTenantId) {
        // SECURITY: Message is deliberately vague — no entity details exposed
        super(String.format(
                "Access denied: user '%s' (tenant '%s') attempted access to tenant '%s'",
                requestingUserId, requestingTenantId, targetTenantId));
        this.requestingUserId = requestingUserId;
        this.requestingTenantId = requestingTenantId;
        this.targetTenantId = targetTenantId;
    }

    public String getRequestingTenantId() {
        return requestingTenantId;
    }

    public String getTargetTenantId() {
        return targetTenantId;
    }

    public String getRequestingUserId() {
        return requestingUserId;
    }
}
