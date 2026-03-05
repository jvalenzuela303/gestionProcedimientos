package com.bariatric.platform.application.dto.response;

import com.bariatric.platform.domain.model.record.RecordType;

import java.time.Instant;

/**
 * Response DTO for clinical record data.
 *
 * <p>NOTE: The evolutionText field is INCLUDED in this response because it is the
 * clinical content a doctor needs to view. However, it is decrypted only at the
 * application layer and must NEVER be logged, cached in Redis, or included in
 * error messages.
 *
 * // SECURITY: evolutionText must not be logged — it contains PHI
 * // COMPLIANCE: HIPAA - Only displayed to authorized DOCTOR/ADMIN roles
 */
public record ClinicalRecordResponse(

        /** Synthetic UUID of this record version. */
        String recordId,

        /** The patient's synthetic UUID. */
        String patientId,

        /** The clinical center UUID (tenant). */
        String clinicalCenterId,

        /** The doctor who authored this record. */
        String doctorId,

        /** The type of clinical encounter. */
        RecordType recordType,

        /**
         * The decrypted clinical evolution text.
         * // SECURITY: PHI — this field must not be logged or cached
         */
        String evolutionText,

        /** Version number in the record chain (1-based). */
        int versionNumber,

        /** UUID of the previous version, null if this is the first version. */
        String previousVersionId,

        /** Whether the digital signature of this record is valid. */
        boolean signatureValid,

        /** Timestamp when the doctor signed this record. */
        Instant signedAt,

        /** Timestamp when this record was created. */
        Instant createdAt

) {
}
