package com.bariatric.platform.infrastructure.security;

import com.nimbusds.jwt.JWTClaimsSet;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.slf4j.MDC;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.security.MessageDigest;
import java.util.HexFormat;
import java.util.List;

/**
 * Spring Security filter that validates JWT Bearer tokens and populates the
 * security context with the authenticated principal on every request.
 *
 * <p>Execution order (defined in SecurityConfig):
 * <ol>
 *   <li>RateLimitingFilter (blocks overloaded clients first)</li>
 *   <li>JwtAuthenticationFilter (validates token, sets SecurityContext)</li>
 *   <li>TenantContextFilter (sets TenantContextHolder from JWT claim)</li>
 *   <li>Spring Security's UsernamePasswordAuthenticationFilter</li>
 * </ol>
 *
 * <p>On successful authentication, this filter sets:
 * <ul>
 *   <li>Spring SecurityContext with userId as principal name</li>
 *   <li>MDC fields: traceId, userId, tenantId, requestId, ipHash</li>
 * </ul>
 *
 * // SECURITY: Token is validated BEFORE any business logic can execute
 * // SECURITY: IP address is SHA-256 hashed before being stored in MDC (never raw IP)
 */
public class JwtAuthenticationFilter extends OncePerRequestFilter {

    private static final Logger log = LoggerFactory.getLogger(JwtAuthenticationFilter.class);

    private static final String AUTHORIZATION_HEADER = "Authorization";
    private static final String BEARER_PREFIX = "Bearer ";
    private static final String ROLE_PREFIX = "ROLE_";

    private final JwtTokenProvider tokenProvider;

    public JwtAuthenticationFilter(JwtTokenProvider tokenProvider) {
        this.tokenProvider = tokenProvider;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request,
                                     HttpServletResponse response,
                                     FilterChain filterChain)
            throws ServletException, IOException {
        try {
            String token = extractToken(request);

            if (token != null && tokenProvider.validateToken(token)) {
                authenticateRequest(token, request);
            }

            filterChain.doFilter(request, response);
        } finally {
            // SECURITY: Always clear MDC after request to prevent context bleed
            MDC.clear();
        }
    }

    /**
     * Sets the Spring SecurityContext and MDC fields from a validated JWT token.
     *
     * @param token   the validated JWT string
     * @param request the current HTTP request
     */
    private void authenticateRequest(String token, HttpServletRequest request) {
        try {
            JWTClaimsSet claims = tokenProvider.extractClaims(token);
            String userId = claims.getSubject();
            String tenantId = (String) claims.getClaim("tenant_id");

            @SuppressWarnings("unchecked")
            List<String> roles = (List<String>) claims.getClaim("roles");
            List<SimpleGrantedAuthority> authorities = roles == null ? List.of() :
                    roles.stream()
                         .map(role -> new SimpleGrantedAuthority(ROLE_PREFIX + role))
                         .toList();

            UsernamePasswordAuthenticationToken authentication =
                    new UsernamePasswordAuthenticationToken(userId, null, authorities);
            SecurityContextHolder.getContext().setAuthentication(authentication);

            // Populate MDC for structured logging — SECURITY: IP is hashed
            String ipHash = hashIp(getClientIp(request));
            MDC.put("userId", userId);
            MDC.put("tenantId", tenantId);
            MDC.put("ipHash", ipHash);
            MDC.put("requestId", request.getHeader("X-Request-ID") != null
                    ? request.getHeader("X-Request-ID")
                    : java.util.UUID.randomUUID().toString());

        } catch (Exception e) {
            // SECURITY: Failure to set context is non-fatal — the request will be rejected
            // by Spring Security's access control as unauthenticated
            log.warn("Failed to set authentication from JWT: {}", e.getMessage());
            SecurityContextHolder.clearContext();
        }
    }

    /**
     * Extracts the Bearer token from the Authorization header.
     *
     * @param request the HTTP request
     * @return the raw JWT string, or null if no valid Bearer header is present
     */
    private String extractToken(HttpServletRequest request) {
        String header = request.getHeader(AUTHORIZATION_HEADER);
        if (header != null && header.startsWith(BEARER_PREFIX)) {
            return header.substring(BEARER_PREFIX.length()).trim();
        }
        return null;
    }

    /**
     * Computes the SHA-256 hash of the client IP address for safe MDC logging.
     * // SECURITY: Raw IP must not appear in logs (GDPR data minimization)
     *
     * @param ip the raw client IP address
     * @return the lowercase hex SHA-256 hash
     */
    private String hashIp(String ip) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hash = digest.digest(ip.getBytes());
            return HexFormat.of().formatHex(hash);
        } catch (Exception e) {
            return "unknown";
        }
    }

    /**
     * Extracts the real client IP address, accounting for reverse proxies.
     *
     * @param request the HTTP request
     * @return the client IP string
     */
    private String getClientIp(HttpServletRequest request) {
        String xForwardedFor = request.getHeader("X-Forwarded-For");
        if (xForwardedFor != null && !xForwardedFor.isBlank()) {
            // Take only the first IP in the chain (original client IP)
            return xForwardedFor.split(",")[0].trim();
        }
        return request.getRemoteAddr();
    }
}
