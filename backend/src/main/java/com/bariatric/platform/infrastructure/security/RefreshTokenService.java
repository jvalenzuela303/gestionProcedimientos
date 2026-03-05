package com.bariatric.platform.infrastructure.security;

import com.bariatric.platform.domain.port.out.AuditLogPort;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.stereotype.Service;

import java.time.Duration;
import java.time.Instant;
import java.util.Set;
import java.util.UUID;

/**
 * Service managing refresh token lifecycle using Redis.
 *
 * <p>Refresh Token Security Model:
 * <ul>
 *   <li>Each refresh token is stored in Redis with its JTI as the key</li>
 *   <li>On use, the old token is invalidated and a new one is issued (rotation)</li>
 *   <li>If an already-invalidated token is presented (token theft indicator),
 *       ALL refresh tokens for that user are immediately revoked</li>
 * </ul>
 *
 * <p>Redis key patterns:
 * <pre>
 * refresh:{userId}:{jti} → "valid"  TTL: 7 days
 * refresh:revoked:{jti}  → "1"      TTL: 7 days (tombstone for rotation)
 * refresh:all:{userId}   → Set of active JTIs for bulk revocation
 * </pre>
 *
 * // SECURITY: Token rotation + theft detection prevent refresh token abuse
 * // COMPLIANCE: HIPAA 45 CFR §164.312(a)(2)(iii) - Automatic logoff via token expiry
 */
@Service
public class RefreshTokenService {

    private static final Logger log = LoggerFactory.getLogger(RefreshTokenService.class);

    private static final String REFRESH_PREFIX = "refresh:";
    private static final String REVOKED_PREFIX = "refresh:revoked:";
    private static final String ALL_TOKENS_PREFIX = "refresh:all:";
    private static final Duration TOKEN_TTL = Duration.ofDays(7);

    private final RedisTemplate<String, String> redisTemplate;
    private final AuditLogPort auditLogPort;

    public RefreshTokenService(RedisTemplate<String, String> redisTemplate,
                                AuditLogPort auditLogPort) {
        this.redisTemplate = redisTemplate;
        this.auditLogPort = auditLogPort;
    }

    /**
     * Stores a new refresh token JTI in Redis after successful authentication or rotation.
     *
     * @param userId the user's UUID
     * @param jti    the JWT ID of the new refresh token
     */
    public void store(UUID userId, String jti) {
        String key = buildKey(userId, jti);
        // SECURITY: Always set TTL on every Redis key — no perpetual keys
        redisTemplate.opsForValue().set(key, "valid", TOKEN_TTL);
        // Track all active JTIs for this user (for bulk revocation)
        redisTemplate.opsForSet().add(ALL_TOKENS_PREFIX + userId.toString(), jti);
        redisTemplate.expire(ALL_TOKENS_PREFIX + userId.toString(), TOKEN_TTL);
        log.debug("Refresh token stored for user: {}, jti: {}", userId, jti);
    }

    /**
     * Validates a refresh token presentation. Implements theft detection:
     * if the JTI was already used (found in the revoked set), all tokens
     * for this user are revoked immediately.
     *
     * @param userId the user's UUID
     * @param jti    the JTI from the presented refresh token
     * @return true if the token is valid and active
     */
    public boolean isValid(UUID userId, String jti) {
        // Check if this JTI has already been used (rotation tombstone)
        Boolean isRevoked = redisTemplate.hasKey(REVOKED_PREFIX + jti);
        if (Boolean.TRUE.equals(isRevoked)) {
            // SECURITY: Token reuse detected — possible token theft
            log.warn("SECURITY: Refresh token reuse detected for user: {} — revoking ALL tokens", userId);
            revokeAll(userId, "TOKEN_REUSE_DETECTED");
            return false;
        }

        // Check if the token is still active
        String key = buildKey(userId, jti);
        return Boolean.TRUE.equals(redisTemplate.hasKey(key));
    }

    /**
     * Performs refresh token rotation: invalidates the old JTI and records it as a
     * rotation tombstone to detect replay attacks.
     *
     * @param userId the user's UUID
     * @param oldJti the JTI of the token being rotated out
     */
    public void rotate(UUID userId, String oldJti) {
        // Remove the active token
        redisTemplate.delete(buildKey(userId, oldJti));
        // Record it as revoked-by-rotation (tombstone for theft detection)
        redisTemplate.opsForValue().set(REVOKED_PREFIX + oldJti, "rotated", TOKEN_TTL);
        // Remove from the user's active set
        redisTemplate.opsForSet().remove(ALL_TOKENS_PREFIX + userId.toString(), oldJti);
        log.debug("Refresh token rotated for user: {}, old jti: {}", userId, oldJti);
    }

    /**
     * Revokes all active refresh tokens for a user. Used for:
     * <ul>
     *   <li>Explicit logout</li>
     *   <li>Token theft detection (reuse of rotated token)</li>
     *   <li>Account security incidents</li>
     * </ul>
     *
     * @param userId the user's UUID
     * @param reason the reason for revocation (for audit logging)
     */
    public void revokeAll(UUID userId, String reason) {
        Set<String> activeJtis = redisTemplate.opsForSet().members(ALL_TOKENS_PREFIX + userId.toString());
        if (activeJtis != null) {
            activeJtis.forEach(jti -> {
                redisTemplate.delete(buildKey(userId, jti));
                redisTemplate.opsForValue().set(REVOKED_PREFIX + jti, "revoked", TOKEN_TTL);
            });
        }
        redisTemplate.delete(ALL_TOKENS_PREFIX + userId.toString());

        // SECURITY: Audit the revocation event
        auditLogPort.logSecurityEvent(
                userId,
                null,
                "REFRESH_TOKEN_ALL_REVOKED",
                "reason=" + reason,
                "system",
                Instant.now()
        );
        log.info("All refresh tokens revoked for user: {}, reason: {}", userId, reason);
    }

    /**
     * Explicitly revokes a single refresh token (e.g., on logout from one device).
     *
     * @param userId the user's UUID
     * @param jti    the JTI to revoke
     */
    public void revoke(UUID userId, String jti) {
        redisTemplate.delete(buildKey(userId, jti));
        redisTemplate.opsForValue().set(REVOKED_PREFIX + jti, "revoked", TOKEN_TTL);
        redisTemplate.opsForSet().remove(ALL_TOKENS_PREFIX + userId.toString(), jti);
        log.debug("Refresh token revoked for user: {}, jti: {}", userId, jti);
    }

    /**
     * Builds the Redis key for a user's active refresh token JTI.
     * Pattern: {@code refresh:{userId}:{jti}}
     * // SECURITY: Key never contains PII or PHI
     */
    private String buildKey(UUID userId, String jti) {
        return REFRESH_PREFIX + userId.toString() + ":" + jti;
    }
}
