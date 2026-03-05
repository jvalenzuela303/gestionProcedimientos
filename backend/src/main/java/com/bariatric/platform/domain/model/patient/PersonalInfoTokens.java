package com.bariatric.platform.domain.model.patient;

/**
 * Tokenized representation of a patient's Personally Identifiable Information (PII).
 *
 * <p>All fields in this record are vault tokens, NOT actual PII values. The real
 * data (name, date of birth, phone, etc.) is stored exclusively in the tokenization
 * vault (e.g., HashiCorp Vault or AWS Secrets Manager) and can only be retrieved
 * by authorized services with appropriate vault policies.
 *
 * <p>This design ensures that:
 * <ul>
 *   <li>A database breach exposes only opaque tokens, not real patient identities</li>
 *   <li>GDPR right-to-erasure can be implemented by deleting vault keys without
 *       altering the database schema (cryptographic erasure)</li>
 *   <li>PII scope is minimized at the application layer</li>
 * </ul>
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.514(b) - De-identification via tokenization
 * // COMPLIANCE: GDPR Art. 17 - Right to erasure via vault key deletion (cryptographic erasure)
 * // SECURITY: These are tokens/references, never plaintext PII — log safely
 */
public record PersonalInfoTokens(

        /**
         * Vault token for the patient's full legal name.
         * Format: {@code tkn_name_<uuid>}
         */
        String nameToken,

        /**
         * Vault token for the patient's date of birth (ISO-8601 date).
         * Format: {@code tkn_dob_<uuid>}
         */
        String dateOfBirthToken,

        /**
         * Vault token for the patient's primary contact phone number.
         * Format: {@code tkn_phone_<uuid>}
         */
        String phoneToken,

        /**
         * Vault token for the patient's email address.
         * Format: {@code tkn_email_<uuid>}
         */
        String emailToken,

        /**
         * Vault token for the patient's national ID or government identifier
         * (e.g., CURP in Mexico, DNI in Spain).
         * Format: {@code tkn_natid_<uuid>}
         */
        String nationalIdToken,

        /**
         * Vault token for the patient's residential address.
         * Format: {@code tkn_addr_<uuid>}
         */
        String addressToken

) {

    /**
     * Canonical constructor — validates that at minimum name and date of birth
     * tokens are present, as these are required for patient identification in
     * clinical workflows.
     */
    public PersonalInfoTokens {
        if (nameToken == null || nameToken.isBlank()) {
            throw new IllegalArgumentException("Name token must not be blank");
        }
        if (dateOfBirthToken == null || dateOfBirthToken.isBlank()) {
            throw new IllegalArgumentException("Date of birth token must not be blank");
        }
    }
}
