package com.bariatric.platform.application.dto.request;

import com.bariatric.platform.domain.model.record.RecordType;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.UUID;

/**
 * Request DTO for creating a new clinical record entry.
 *
 * <p>The evolution text is provided in plaintext by the client. It will be encrypted
 * before persistence by the ClinicalRecordRepositoryAdapter.
 *
 * // SECURITY: evolutionText is clinical PHI — it must be encrypted before persistence
 * // COMPLIANCE: HIPAA 45 CFR §164.312(a)(2)(iv) - Encryption of PHI at rest
 */
public record CreateClinicalRecordRequest(

        /**
         * The patient for whom this clinical record is being created.
         */
        @NotNull(message = "Patient ID is required")
        UUID patientId,

        /**
         * The type of clinical encounter being documented.
         */
        @NotNull(message = "Record type is required")
        RecordType recordType,

        /**
         * The clinical evolution note text.
         * // SECURITY: This is PHI — encrypted before database persistence
         */
        @NotBlank(message = "Evolution text is required")
        @Size(max = 50000, message = "Evolution text must not exceed 50000 characters")
        String evolutionText,

        /**
         * The doctor's digital signature for this record.
         * Must be the SHA-256 hash of (doctorId + patientId + evolutionText + timestamp)
         * signed with the doctor's vault-stored private key.
         *
         * // SECURITY: Signature is validated server-side before record is accepted
         */
        @NotBlank(message = "Digital signature is required for clinical records")
        String digitalSignature,

        /**
         * If provided, this record is a new version of an existing record chain.
         * If null, this creates a new independent record entry.
         */
        UUID previousRecordId

) {
}
