package com.bariatric.platform.infrastructure.security;

import com.bariatric.platform.domain.model.shared.TenantId;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;

/**
 * Filter that populates the {@link TenantContextHolder} from the authenticated JWT's
 * {@code tenant_id} claim.
 *
 * <p>Runs after {@link JwtAuthenticationFilter} in the filter chain to ensure
 * the JWT has already been validated and parsed.
 *
 * <p>Critical: The finally block MUST clear the tenant context to prevent
 * tenant bleed between requests processed on the same thread.
 *
 * // SECURITY: TenantContextHolder.clear() in finally block prevents context leak
 * // COMPLIANCE: HIPAA - Tenant context is mandatory for all data access operations
 */
public class TenantContextFilter extends OncePerRequestFilter {

    private static final Logger log = LoggerFactory.getLogger(TenantContextFilter.class);

    private final JwtTokenProvider tokenProvider;

    public TenantContextFilter(JwtTokenProvider tokenProvider) {
        this.tokenProvider = tokenProvider;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request,
                                     HttpServletResponse response,
                                     FilterChain filterChain)
            throws ServletException, IOException {
        try {
            String authHeader = request.getHeader("Authorization");
            if (authHeader != null && authHeader.startsWith("Bearer ")) {
                String token = authHeader.substring(7).trim();
                if (tokenProvider.validateToken(token)) {
                    String tenantIdStr = tokenProvider.extractTenantId(token);
                    if (tenantIdStr != null && !tenantIdStr.isBlank()) {
                        TenantId tenantId = TenantId.of(tenantIdStr);
                        TenantContextHolder.setCurrentTenant(tenantId);
                        log.debug("Tenant context set: {}", tenantId);
                    }
                }
            }
            filterChain.doFilter(request, response);
        } finally {
            // SECURITY: MUST clear to prevent tenant context bleed in thread pools
            TenantContextHolder.clear();
        }
    }
}
