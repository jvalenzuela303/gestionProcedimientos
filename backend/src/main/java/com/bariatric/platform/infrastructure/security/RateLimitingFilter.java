package com.bariatric.platform.infrastructure.security;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.http.HttpStatus;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.time.Duration;
import java.util.concurrent.atomic.AtomicBoolean;

/**
 * Redis-backed fixed-window rate limiting filter.
 *
 * <p>Implements a fixed-window counter to protect the API from abuse:
 * <ul>
 *   <li>Default: 100 requests per minute per client IP</li>
 *   <li>Auth endpoints (/api/v1/auth/**): 10 requests per minute (brute-force protection)</li>
 * </ul>
 *
 * <p>Redis key pattern: {@code ratelimit:{ipHash}:{endpoint_category}}
 * TTL: 60 seconds per window.
 *
 * <p>Uses INCR + EXPIRE (no Lua/EVAL) to stay compatible with hardened Redis
 * configurations where the EVAL command is disabled.
 *
 * // SECURITY: Rate limiting is the first line of defense against brute-force attacks
 * // SECURITY: Key uses IP hash (not raw IP) to avoid storing PII in Redis
 */
public class RateLimitingFilter extends OncePerRequestFilter {

    private static final Logger log = LoggerFactory.getLogger(RateLimitingFilter.class);

    private static final int DEFAULT_LIMIT = 100;
    private static final int AUTH_LIMIT = 10;
    private static final int WINDOW_SECONDS = 60;

    private final RedisTemplate<String, String> redisTemplate;

    // Suppress repeated Redis error logs after the first failure — avoids log flooding
    private final AtomicBoolean redisErrorLogged = new AtomicBoolean(false);

    public RateLimitingFilter(RedisTemplate<String, String> redisTemplate) {
        this.redisTemplate = redisTemplate;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request,
                                     HttpServletResponse response,
                                     FilterChain filterChain)
            throws ServletException, IOException {
        String clientIp = getClientIp(request);
        String path = request.getRequestURI();
        boolean isAuthEndpoint = path.startsWith("/api/v1/auth/");
        int limit = isAuthEndpoint ? AUTH_LIMIT : DEFAULT_LIMIT;
        String category = isAuthEndpoint ? "auth" : "api";

        // SECURITY: Use IP hash as key to avoid storing raw IP in Redis
        String ipHash = simpleHash(clientIp);
        String redisKey = "ratelimit:" + ipHash + ":" + category;

        try {
            // INCR is atomic — safe without Lua scripting
            Long count = redisTemplate.opsForValue().increment(redisKey);
            if (count != null && count == 1L) {
                // First request in window — set TTL so the key expires automatically
                redisTemplate.expire(redisKey, Duration.ofSeconds(WINDOW_SECONDS));
            }

            if (count != null && count > limit) {
                log.warn("Rate limit exceeded: ipHash={}, path={}, category={}, count={}",
                        ipHash, path, category, count);
                response.setStatus(HttpStatus.TOO_MANY_REQUESTS.value());
                response.setContentType("application/problem+json");
                response.getWriter().write("""
                        {"type":"about:blank","title":"Too Many Requests","status":429,
                        "detail":"Rate limit exceeded. Please retry after 60 seconds."}
                        """);
                return;
            }

            // Reset logged flag when Redis recovers
            redisErrorLogged.set(false);

        } catch (Exception e) {
            // SECURITY: If Redis is unavailable, allow the request rather than blocking all traffic.
            // This is the "fail open" choice — acceptable for rate limiting (not authentication).
            if (redisErrorLogged.compareAndSet(false, true)) {
                log.warn("Rate limiting Redis unavailable — failing open. Cause: {}. "
                        + "Subsequent errors suppressed until Redis recovers.", e.getMessage());
            }
        }

        filterChain.doFilter(request, response);
    }

    /**
     * Simple hash of the IP address for Redis key (not SHA-256 level, just obfuscation for keys).
     * Full SHA-256 hashing is done in JwtAuthenticationFilter for MDC logging.
     *
     * @param ip the client IP
     * @return a compact key-safe representation
     */
    private String simpleHash(String ip) {
        return String.valueOf(Math.abs(ip.hashCode()));
    }

    /**
     * Extracts the real client IP, accounting for reverse proxies.
     *
     * @param request the HTTP request
     * @return the client IP string
     */
    private String getClientIp(HttpServletRequest request) {
        String xForwardedFor = request.getHeader("X-Forwarded-For");
        if (xForwardedFor != null && !xForwardedFor.isBlank()) {
            return xForwardedFor.split(",")[0].trim();
        }
        return request.getRemoteAddr();
    }
}
