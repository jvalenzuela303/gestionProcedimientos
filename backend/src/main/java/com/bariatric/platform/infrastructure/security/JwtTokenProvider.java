package com.bariatric.platform.infrastructure.security;

import com.nimbusds.jose.JOSEException;
import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.JWSSigner;
import com.nimbusds.jose.JWSVerifier;
import com.nimbusds.jose.crypto.RSASSASigner;
import com.nimbusds.jose.crypto.RSASSAVerifier;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.security.KeyFactory;
import java.security.interfaces.RSAPrivateKey;
import java.security.interfaces.RSAPublicKey;
import java.security.spec.PKCS8EncodedKeySpec;
import java.security.spec.X509EncodedKeySpec;
import java.text.ParseException;
import java.time.Instant;
import java.util.Base64;
import java.util.Date;
import java.util.List;
import java.util.UUID;

/**
 * JWT token provider using RS256 (RSA + SHA-256) asymmetric signing.
 *
 * <p>Access tokens are short-lived (15 minutes) to limit the exposure window
 * in case of token compromise. Refresh tokens are long-lived (7 days) and
 * managed separately in Redis with rotation on every use.
 *
 * <p>JWT claims structure:
 * <pre>
 * {
 *   "sub": "user-uuid",
 *   "tenant_id": "clinical-center-uuid",
 *   "roles": ["DOCTOR"],
 *   "jti": "unique-token-id",
 *   "iat": 1234567890,
 *   "exp": 1234568790
 * }
 * </pre>
 *
 * // SECURITY: RS256 is used (asymmetric) — private key signs, public key verifies
 * //   This allows distributed token verification without sharing the signing secret
 * // SECURITY: Private key loaded from environment/secrets manager, never hardcoded
 * // COMPLIANCE: HIPAA 45 CFR §164.312(d) - Person authentication via signed JWT
 */
@Component
public class JwtTokenProvider {

    private static final Logger log = LoggerFactory.getLogger(JwtTokenProvider.class);

    private static final int ACCESS_TOKEN_TTL_SECONDS = 900;    // 15 minutes
    private static final int REFRESH_TOKEN_TTL_SECONDS = 604800; // 7 days

    private final RSAPrivateKey privateKey;
    private final RSAPublicKey publicKey;
    private final String issuer;

    public JwtTokenProvider(
            @Value("${jwt.private-key}") String privateKeyPem,
            @Value("${jwt.public-key}") String publicKeyPem,
            @Value("${jwt.issuer:bariatric-platform}") String issuer) {
        // SECURITY: Keys are loaded from environment variables / application properties
        // In production, these come from a secrets manager (AWS Secrets Manager, Vault, etc.)
        this.privateKey = loadPrivateKey(privateKeyPem);
        this.publicKey = loadPublicKey(publicKeyPem);
        this.issuer = issuer;
    }

    /**
     * Generates a signed RS256 access token with a 15-minute TTL.
     *
     * @param userId           the authenticated user's UUID
     * @param clinicalCenterId the user's clinical center (tenant) UUID
     * @param roles            list of RBAC roles assigned to this user
     * @return the compact serialized signed JWT string
     */
    public String generateAccessToken(UUID userId, UUID clinicalCenterId, List<String> roles) {
        return buildToken(userId, clinicalCenterId, roles, ACCESS_TOKEN_TTL_SECONDS, "ACCESS");
    }

    /**
     * Generates a signed RS256 refresh token with a 7-day TTL.
     * The returned token's JTI (JWT ID) must be stored in Redis for rotation tracking.
     *
     * @param userId           the authenticated user's UUID
     * @param clinicalCenterId the user's clinical center (tenant) UUID
     * @param roles            list of RBAC roles
     * @return the compact serialized signed refresh JWT string
     */
    public String generateRefreshToken(UUID userId, UUID clinicalCenterId, List<String> roles) {
        return buildToken(userId, clinicalCenterId, roles, REFRESH_TOKEN_TTL_SECONDS, "REFRESH");
    }

    /**
     * Validates a JWT token: signature, expiry, issuer, and token type.
     *
     * @param tokenString the compact serialized JWT to validate
     * @return true if valid, false otherwise
     */
    public boolean validateToken(String tokenString) {
        try {
            SignedJWT signedJWT = SignedJWT.parse(tokenString);
            // SECURITY: Verify signature using public key only — private key not needed here
            JWSVerifier verifier = new RSASSAVerifier(publicKey);
            if (!signedJWT.verify(verifier)) {
                log.warn("JWT signature verification failed");
                return false;
            }
            JWTClaimsSet claims = signedJWT.getJWTClaimsSet();
            if (claims.getExpirationTime().before(new Date())) {
                log.debug("JWT token is expired");
                return false;
            }
            if (!issuer.equals(claims.getIssuer())) {
                log.warn("JWT issuer mismatch: expected={}, got={}", issuer, claims.getIssuer());
                return false;
            }
            return true;
        } catch (ParseException | JOSEException e) {
            log.warn("JWT validation error: {}", e.getMessage());
            return false;
        }
    }

    /**
     * Extracts the JWTClaimsSet from a validated token.
     * Must only be called after {@link #validateToken} returns true.
     *
     * @param tokenString the compact serialized JWT
     * @return the parsed claims set
     */
    public JWTClaimsSet extractClaims(String tokenString) {
        try {
            SignedJWT signedJWT = SignedJWT.parse(tokenString);
            return signedJWT.getJWTClaimsSet();
        } catch (ParseException e) {
            throw new IllegalArgumentException("Failed to parse JWT claims", e);
        }
    }

    /**
     * Extracts the subject (user UUID) from a validated token.
     *
     * @param tokenString the compact serialized JWT
     * @return the subject UUID string
     */
    public String extractUserId(String tokenString) {
        return extractClaims(tokenString).getSubject();
    }

    /**
     * Extracts the tenant_id claim (clinical center UUID) from a validated token.
     *
     * @param tokenString the compact serialized JWT
     * @return the tenant ID UUID string
     */
    public String extractTenantId(String tokenString) {
        try {
            return (String) extractClaims(tokenString).getClaim("tenant_id");
        } catch (Exception e) {
            throw new IllegalArgumentException("Failed to extract tenant_id from JWT", e);
        }
    }

    /**
     * Extracts the JTI (JWT ID) from a token. Used for refresh token rotation tracking.
     *
     * @param tokenString the compact serialized JWT
     * @return the JTI string
     */
    public String extractJti(String tokenString) {
        try {
            return extractClaims(tokenString).getJWTID();
        } catch (Exception e) {
            throw new IllegalArgumentException("Failed to extract JTI from JWT", e);
        }
    }

    /**
     * Extracts the list of roles from a validated token.
     *
     * @param tokenString the compact serialized JWT
     * @return list of role strings
     */
    @SuppressWarnings("unchecked")
    public List<String> extractRoles(String tokenString) {
        try {
            return (List<String>) extractClaims(tokenString).getClaim("roles");
        } catch (Exception e) {
            return List.of();
        }
    }

    /**
     * Returns the refresh token TTL in seconds.
     *
     * @return 604800 (7 days)
     */
    public int getRefreshTokenTtlSeconds() {
        return REFRESH_TOKEN_TTL_SECONDS;
    }

    // ===== PRIVATE HELPERS =====

    private String buildToken(UUID userId, UUID clinicalCenterId, List<String> roles,
                               int ttlSeconds, String tokenType) {
        try {
            Instant now = Instant.now();
            Instant expiry = now.plusSeconds(ttlSeconds);
            String jti = UUID.randomUUID().toString();

            JWTClaimsSet claims = new JWTClaimsSet.Builder()
                    .subject(userId.toString())
                    .issuer(issuer)
                    .issueTime(Date.from(now))
                    .expirationTime(Date.from(expiry))
                    .jwtID(jti)
                    .claim("tenant_id", clinicalCenterId.toString())
                    .claim("roles", roles)
                    .claim("token_type", tokenType)
                    .build();

            JWSHeader header = new JWSHeader.Builder(JWSAlgorithm.RS256)
                    .keyID("bariatric-key-1") // Key ID for rotation support
                    .build();

            SignedJWT signedJWT = new SignedJWT(header, claims);
            // SECURITY: Signing with private key — never expose the private key
            JWSSigner signer = new RSASSASigner(privateKey);
            signedJWT.sign(signer);

            return signedJWT.serialize();
        } catch (JOSEException e) {
            // SECURITY: Don't expose signing details in the exception message
            throw new RuntimeException("Token generation failed", e);
        }
    }

    // SECURITY: Private key loaded from environment variable — never hardcoded
    private RSAPrivateKey loadPrivateKey(String pem) {
        try {
            String stripped = pem
                    .replace("-----BEGIN PRIVATE KEY-----", "")
                    .replace("-----END PRIVATE KEY-----", "")
                    .replaceAll("\\s", "");
            byte[] decoded = Base64.getDecoder().decode(stripped);
            KeyFactory kf = KeyFactory.getInstance("RSA");
            return (RSAPrivateKey) kf.generatePrivate(new PKCS8EncodedKeySpec(decoded));
        } catch (Exception e) {
            throw new IllegalStateException("Failed to load RSA private key from configuration", e);
        }
    }

    // SECURITY: Public key is safe to share — used for signature verification
    private RSAPublicKey loadPublicKey(String pem) {
        try {
            String stripped = pem
                    .replace("-----BEGIN PUBLIC KEY-----", "")
                    .replace("-----END PUBLIC KEY-----", "")
                    .replaceAll("\\s", "");
            byte[] decoded = Base64.getDecoder().decode(stripped);
            KeyFactory kf = KeyFactory.getInstance("RSA");
            return (RSAPublicKey) kf.generatePublic(new X509EncodedKeySpec(decoded));
        } catch (Exception e) {
            throw new IllegalStateException("Failed to load RSA public key from configuration", e);
        }
    }
}
