package com.bariatric.platform.domain.port.out;

/**
 * Output port for PII tokenization and detokenization operations.
 *
 * <p>Tokenization is the primary mechanism for protecting PHI/PII in this platform.
 * Instead of storing real personal data (names, DOB, phone numbers) in the database,
 * only opaque tokens are stored. The actual data lives in a secure vault service.
 *
 * <p>This design enables GDPR right-to-erasure through cryptographic erasure:
 * deleting the vault key makes the token permanently irrecoverable without any
 * database modification.
 *
 * <p>The implementation ({@code TokenizationAdapter}) will call an external vault
 * service (e.g., HashiCorp Vault Transit Secrets Engine or AWS Macie).
 *
 * // SECURITY: This port handles the most sensitive operation in the system
 * // COMPLIANCE: HIPAA 45 CFR §164.514(b) - Expert determination de-identification
 * // COMPLIANCE: GDPR Art. 17 - Right to erasure via vault key deletion
 */
public interface TokenizationPort {

    /**
     * Tokenizes a plaintext PII value, storing it securely in the vault and returning
     * an opaque token that can be safely stored in the application database.
     *
     * <p>The same plaintext value will produce different tokens each time (non-deterministic
     * by default) to prevent correlation attacks between records.
     *
     * @param plaintext the PII value to protect — MUST NOT be logged
     * @return an opaque token string, safe to store in the database
     * @throws TokenizationException if the vault service is unavailable or rejects the request
     */
    String tokenize(String plaintext);

    /**
     * Detokenizes a vault token back to its original plaintext PII value.
     *
     * <p>This operation should only be called when the plaintext is explicitly needed
     * for clinical operations (e.g., displaying patient name in the UI after authorization).
     * The result must NEVER be stored in the database or written to logs.
     *
     * @param token the opaque token previously returned by {@link #tokenize}
     * @return the original plaintext PII value
     * @throws TokenizationException if the token is invalid, expired, or the vault is unavailable
     */
    String detokenize(String token);

    /**
     * Permanently destroys a vault token and its associated plaintext value.
     * After calling this method, the token can never be detokenized.
     *
     * <p>This implements GDPR right-to-erasure without modifying the database.
     *
     * @param token the token to permanently destroy
     * // COMPLIANCE: GDPR Art. 17 - Implements cryptographic erasure for right-to-be-forgotten
     */
    void destroy(String token);
}
