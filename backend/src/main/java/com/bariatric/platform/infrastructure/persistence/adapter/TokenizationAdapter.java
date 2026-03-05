package com.bariatric.platform.infrastructure.persistence.adapter;

import com.bariatric.platform.domain.port.out.TokenizationPort;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Tokenization adapter — current implementation uses an in-memory store for development.
 *
 * <p>PRODUCTION REPLACEMENT REQUIRED: This implementation must be replaced with
 * a HashiCorp Vault Transit Secrets Engine or AWS Macie integration before any
 * patient data is processed in a production environment.
 *
 * <p>The in-memory implementation is suitable for:
 * <ul>
 *   <li>Local development and unit testing</li>
 *   <li>Integration tests with Testcontainers</li>
 * </ul>
 *
 * <p>Production requirements for the vault implementation:
 * <ul>
 *   <li>Non-deterministic tokenization (same plaintext = different token each time)</li>
 *   <li>Vault HA (high availability) with failover</li>
 *   <li>Audit trail in vault for all tokenize/detokenize operations</li>
 *   <li>Separate vault namespaces per tenant</li>
 *   <li>Token TTL aligned with data retention policy</li>
 * </ul>
 *
 * // SECURITY: IN-MEMORY ONLY — replace with HashiCorp Vault in production
 * // COMPLIANCE: HIPAA 45 CFR §164.514(b) - This placeholder does NOT satisfy
 * //   de-identification requirements for production PHI processing
 */
@Component
public class TokenizationAdapter implements TokenizationPort {

    private static final Logger log = LoggerFactory.getLogger(TokenizationAdapter.class);

    private static final String TOKEN_PREFIX = "tkn_";

    // IN-MEMORY STORE — NOT FOR PRODUCTION USE
    // SECURITY: Replace this Map with HashiCorp Vault Transit Engine calls
    private final Map<String, String> tokenStore = new ConcurrentHashMap<>();
    private final Map<String, String> reverseStore = new ConcurrentHashMap<>();

    @Override
    public String tokenize(String plaintext) {
        if (plaintext == null || plaintext.isBlank()) {
            throw new IllegalArgumentException("Cannot tokenize null or blank value");
        }
        // Non-deterministic: each call produces a new token even for the same plaintext
        // SECURITY: This is the correct behavior — prevents correlation attacks
        String token = TOKEN_PREFIX + UUID.randomUUID().toString().replace("-", "");
        tokenStore.put(token, plaintext);
        reverseStore.put(plaintext, token); // NOTE: in-memory reverse is not used in vault

        // SECURITY: Log only the token, NEVER the plaintext
        log.debug("Tokenized PII value -> token: {}", token);
        return token;
    }

    @Override
    public String detokenize(String token) {
        if (token == null || !token.startsWith(TOKEN_PREFIX)) {
            throw new TokenizationException("Invalid token format: " + token);
        }
        String plaintext = tokenStore.get(token);
        if (plaintext == null) {
            throw new TokenizationException("Token not found or already destroyed: " + token);
        }
        // SECURITY: Log only that detokenization occurred, not the plaintext result
        log.debug("Detokenized token: {} — plaintext retrieved (not logged)", token);
        return plaintext;
    }

    @Override
    public void destroy(String token) {
        if (token == null) return;
        String plaintext = tokenStore.remove(token);
        if (plaintext != null) {
            reverseStore.remove(plaintext);
        }
        // COMPLIANCE: GDPR Art. 17 - Cryptographic erasure: token is now permanently irrecoverable
        log.info("Token destroyed (GDPR erasure): {}", token);
    }

    /**
     * Exception for tokenization service failures.
     *
     * // SECURITY: Exception messages must not contain the plaintext value
     */
    public static class TokenizationException extends RuntimeException {
        public TokenizationException(String message) {
            super(message);
        }

        public TokenizationException(String message, Throwable cause) {
            super(message, cause);
        }
    }
}
