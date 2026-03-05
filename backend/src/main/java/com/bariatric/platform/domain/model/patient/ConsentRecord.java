package com.bariatric.platform.domain.model.patient;

import java.time.Instant;

/**
 * Immutable record of a patient's digital informed consent for bariatric treatment
 * and data processing activities.
 *
 * <p>Digital consent is a legal and regulatory requirement under:
 * <ul>
 *   <li>HIPAA 45 CFR §164.508 — Authorization for uses and disclosures</li>
 *   <li>GDPR Art. 7 — Conditions for consent</li>
 *   <li>Mexican NOM-004-SSA3-2012 — Clinical record standards (if applicable)</li>
 * </ul>
 *
 * <p>The consent is cryptographically anchored through an e-signature hash and
 * IP hash to provide non-repudiation without storing PII (the actual IP).
 *
 * // COMPLIANCE: GDPR Art. 7 - Explicit, informed, and revocable consent
 * // COMPLIANCE: HIPAA 45 CFR §164.508 - Patient authorization documented
 */
public record ConsentRecord(

        /**
         * Exact timestamp when the patient digitally accepted the consent document.
         * Stored in UTC.
         */
        Instant consentedAt,

        /**
         * SHA-256 hash of the patient's IP address at the time of consent.
         * // SECURITY: IP is hashed to avoid storing PII while preserving audit trail
         * // COMPLIANCE: GDPR Art. 25 - Data minimization: hash instead of raw IP
         */
        String ipHash,

        /**
         * Version identifier of the consent document that was presented to the patient
         * (e.g., "v2.3-bariatric-consent-es"). Required for consent refresh when
         * document versions are updated.
         */
        String documentVersion,

        /**
         * SHA-256 hash of the e-signature provided by the patient.
         * The actual signature bytes are not stored in the platform.
         * // SECURITY: Hash provides integrity verification without storing biometric signature data
         */
        String eSignatureHash,

        /**
         * Whether the patient explicitly consented to clinical data being used
         * for AI model training (optional consent — must default to false).
         * // COMPLIANCE: GDPR Art. 22 - Automated decision-making: separate consent required
         */
        boolean dataForAiTrainingConsented,

        /**
         * Whether the patient consented to sharing anonymized data for research.
         * // COMPLIANCE: GDPR Art. 9(2)(j) - Scientific research processing
         */
        boolean dataForResearchConsented

) {

    /**
     * Canonical constructor with validation.
     *
     * @throws IllegalArgumentException if required consent fields are missing
     */
    public ConsentRecord {
        if (consentedAt == null) {
            throw new IllegalArgumentException("Consent timestamp must not be null");
        }
        if (ipHash == null || ipHash.isBlank()) {
            throw new IllegalArgumentException("IP hash must not be blank");
        }
        if (documentVersion == null || documentVersion.isBlank()) {
            throw new IllegalArgumentException("Document version must not be blank");
        }
        if (eSignatureHash == null || eSignatureHash.isBlank()) {
            throw new IllegalArgumentException("E-signature hash must not be blank");
        }
    }

    /**
     * Factory method to create a minimal consent record with no optional data consents.
     * Optional research and AI training consents default to false (opt-in model).
     *
     * @param consentedAt      timestamp of consent
     * @param ipHash           SHA-256 of the consenting IP address
     * @param documentVersion  version of the presented consent document
     * @param eSignatureHash   SHA-256 of the patient's e-signature
     * @return a new ConsentRecord with research and AI training consents set to false
     */
    public static ConsentRecord minimal(Instant consentedAt, String ipHash,
                                        String documentVersion, String eSignatureHash) {
        return new ConsentRecord(consentedAt, ipHash, documentVersion, eSignatureHash, false, false);
    }
}
