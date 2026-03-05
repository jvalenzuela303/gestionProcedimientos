package com.bariatric.platform.infrastructure.config;

import com.bariatric.platform.domain.port.out.AuditLogPort;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import org.aspectj.lang.JoinPoint;
import org.aspectj.lang.annotation.AfterReturning;
import org.aspectj.lang.annotation.Aspect;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.slf4j.MDC;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;

import java.time.Instant;
import java.util.UUID;

/**
 * AOP aspect providing automatic audit logging for persistence adapter write operations.
 *
 * <p>This aspect intercepts calls to {@code save()} methods on persistence adapters and
 * automatically records audit entries. This provides defense-in-depth: even if a use-case
 * interactor fails to call auditLogPort explicitly, persistence writes are still audited.
 *
 * <p>The aspect targets the {@code save} method in the {@code infrastructure.persistence.adapter}
 * package. Business logic and domain services are NOT intercepted here.
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.312(b) - Automatic audit controls via AOP
 */
@Aspect
@Component
public class AuditLogAspect {

    private static final Logger log = LoggerFactory.getLogger(AuditLogAspect.class);

    private final AuditLogPort auditLogPort;

    public AuditLogAspect(AuditLogPort auditLogPort) {
        this.auditLogPort = auditLogPort;
    }

    /**
     * After any successful {@code save()} call in persistence adapters,
     * write an audit entry capturing the actor and entity type.
     *
     * <p>The entity type is derived from the first argument's class name.
     * // SECURITY: Only entity type name is logged — no entity content
     *
     * @param joinPoint the intercepted join point
     * @param result    the return value from the save operation
     */
    @AfterReturning(
            pointcut = "execution(* com.bariatric.platform.infrastructure.persistence.adapter.*Adapter.save(..))",
            returning = "result"
    )
    public void afterSave(JoinPoint joinPoint, Object result) {
        try {
            String entityType = resolveEntityType(joinPoint);
            String entityId = resolveEntityId(result);
            UUID userId = resolveCurrentUserId();
            UUID tenantId = resolveTenantId();
            String ipHash = MDC.get("ipHash");
            String action = "PERSIST_" + entityType.toUpperCase();

            auditLogPort.log(userId, tenantId, action, entityType, entityId,
                    ipHash != null ? ipHash : "unknown", Instant.now());

        } catch (Exception e) {
            // Audit failure must not propagate — log only
            log.error("AuditLogAspect: failed to write audit entry: {}", e.getMessage());
        }
    }

    /**
     * Derives the entity type name from the save method's first argument class.
     */
    private String resolveEntityType(JoinPoint joinPoint) {
        Object[] args = joinPoint.getArgs();
        if (args.length > 0 && args[0] != null) {
            return args[0].getClass().getSimpleName().replace("Entity", "");
        }
        return "Unknown";
    }

    /**
     * Attempts to extract an entity ID from the result object using reflection.
     * Falls back to "unknown" if the entity doesn't expose a getId() method.
     */
    private String resolveEntityId(Object result) {
        if (result == null) return "unknown";
        try {
            var method = result.getClass().getMethod("getId");
            Object id = method.invoke(result);
            return id != null ? id.toString() : "unknown";
        } catch (Exception e) {
            return "unknown";
        }
    }

    /**
     * Extracts the current authenticated user's UUID from the security context.
     * Falls back to a system UUID for background/scheduled operations.
     */
    private UUID resolveCurrentUserId() {
        try {
            var auth = SecurityContextHolder.getContext().getAuthentication();
            if (auth != null && auth.isAuthenticated() && auth.getName() != null) {
                return UUID.fromString(auth.getName());
            }
        } catch (Exception e) {
            // Fall through to system UUID
        }
        // System/background operation
        return UUID.fromString("00000000-0000-0000-0000-000000000001");
    }

    /**
     * Extracts the current tenant from TenantContextHolder.
     * Falls back to null UUID for non-tenant-scoped operations.
     */
    private UUID resolveTenantId() {
        try {
            var tenant = TenantContextHolder.getCurrentTenant();
            return tenant != null ? tenant.value() : null;
        } catch (Exception e) {
            return null;
        }
    }
}
