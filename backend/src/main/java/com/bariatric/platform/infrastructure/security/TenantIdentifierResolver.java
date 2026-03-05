package com.bariatric.platform.infrastructure.security;

import com.bariatric.platform.domain.model.shared.TenantId;
import org.hibernate.cfg.AvailableSettings;
import org.hibernate.context.spi.CurrentTenantIdentifierResolver;
import org.springframework.boot.autoconfigure.orm.jpa.HibernatePropertiesCustomizer;
import org.springframework.stereotype.Component;

import java.util.Map;
import java.util.UUID;

/**
 * Hibernate {@link CurrentTenantIdentifierResolver} that reads the current tenant
 * from {@link TenantContextHolder}.
 *
 * <p>Populated per-request by {@link TenantContextFilter} from the JWT {@code tenant_id} claim.
 * Returns {@code null} when no tenant context is set (e.g., during application startup or
 * unauthenticated requests), allowing Hibernate to boot without a tenant context.
 *
 * <p>Registered as a Hibernate property via {@link HibernatePropertiesCustomizer} to avoid
 * circular dependency issues with direct JPA auto-configuration.
 *
 * // COMPLIANCE: HIPAA — Tenant context is enforced at every data access layer.
 * //   This resolver is the Hibernate-level enforcement complementing RLS policies.
 */
@Component
public class TenantIdentifierResolver
        implements CurrentTenantIdentifierResolver<UUID>, HibernatePropertiesCustomizer {

    /**
     * Nil UUID used as a safe placeholder for unauthenticated/public requests
     * (e.g., /auth/login). No actual schema switching occurs for this identifier
     * since there is no MultiTenantConnectionProvider configured — Hibernate
     * uses the default 'public' schema.
     */
    public static final UUID PUBLIC_TENANT = new UUID(0L, 0L);

    /**
     * Returns the current tenant UUID from the request-scoped {@link TenantContextHolder}.
     * Falls back to {@link #PUBLIC_TENANT} for unauthenticated/public endpoints
     * (e.g., /auth/login) to avoid Hibernate's "no tenant identifier specified" exception.
     *
     * @return the current tenant UUID, never null
     */
    @Override
    public UUID resolveCurrentTenantIdentifier() {
        TenantId tenantId = TenantContextHolder.getCurrentTenant();
        return (tenantId != null) ? tenantId.value() : PUBLIC_TENANT;
    }

    /**
     * Returns {@code false} so that Hibernate does not validate existing sessions
     * against the current tenant — required because tenant context is set per-request,
     * not per-session.
     */
    @Override
    public boolean validateExistingCurrentSessions() {
        return false;
    }


    /**
     * Registers this resolver in Hibernate's properties map via
     * {@link HibernatePropertiesCustomizer}, avoiding any circular dependency
     * with the {@code EntityManagerFactory} bean.
     */
    @Override
    public void customize(Map<String, Object> hibernateProperties) {
        hibernateProperties.put(
                AvailableSettings.MULTI_TENANT_IDENTIFIER_RESOLVER, this);
    }
}
