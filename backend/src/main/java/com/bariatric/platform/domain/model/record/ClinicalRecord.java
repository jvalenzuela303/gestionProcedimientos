package com.bariatric.platform.domain.model.record;

import com.bariatric.platform.domain.model.shared.DoctorId;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.time.Instant;

/**
 * Immutable, append-only clinical record entry in the bariatric patient's medical file.
 *
 * <p>Clinical records implement event-sourced versioning: each update creates a NEW record
 * with a reference to the {@code previousVersionId}. Records are NEVER modified in place.
 * This provides a complete, tamper-evident audit trail of all clinical documentation.
 *
 * <p>The {@code evolutionText} field contains the clinical note text, which is stored
 * encrypted at rest using application-level encryption (not shown here — handled by the
 * persistence adapter using AES-256-GCM).
 *
 * <p>The {@code digitalSignature} field is the SHA-256 hash of
 * {@code (doctorId + patientId + evolutionText + signedAt)} signed with the doctor's
 * private key stored in the vault. This provides non-repudiation for clinical notes.
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.312(c)(2) - Mechanism to authenticate electronic PHI
 * // COMPLIANCE: NOM-004-SSA3-2012 - Clinical record integrity requirements
 */
public record ClinicalRecord(

        /** Unique identifier for this specific version of the clinical record. */
        ClinicalRecordId recordId,

        /** The patient whose care this record documents. */
        PatientId patientId,

        /**
         * The clinical center where this record was created.
         * Used for multi-tenant isolation.
         */
        TenantId clinicalCenterId,

        /** The doctor who authored and digitally signed this record. */
        DoctorId doctorId,

        /** The type of clinical encounter documented in this record. */
        RecordType recordType,

        /**
         * The clinical evolution note text.
         * Stored encrypted at rest (AES-256-GCM via persistence adapter).
         * // COMPLIANCE: HIPAA - This field contains PHI — encrypted before persistence
         */
        String evolutionText,

        /** The version number of this record in the patient's record chain (1-based). */
        int versionNumber,

        /**
         * Reference to the immediately preceding version of this record.
         * Null for the first version of any record chain.
         */
        ClinicalRecordId previousVersionId,

        /**
         * Digital signature anchoring the authenticity and integrity of this record.
         * SHA-256 of {@code (doctorId + patientId + evolutionText + signedAt)} signed with
         * the doctor's vault-stored private key.
         * // SECURITY: Signature verification required before record display
         */
        String digitalSignature,

        /** Timestamp when the doctor digitally signed this record version. */
        Instant signedAt,

        /** Timestamp when this record version was created in the system. */
        Instant createdAt

) {

    /**
     * Canonical constructor with validation.
     */
    public ClinicalRecord {
        if (recordId == null) throw new IllegalArgumentException("RecordId must not be null");
        if (patientId == null) throw new IllegalArgumentException("PatientId must not be null");
        if (clinicalCenterId == null) throw new IllegalArgumentException("ClinicalCenterId must not be null");
        if (doctorId == null) throw new IllegalArgumentException("DoctorId must not be null");
        if (recordType == null) throw new IllegalArgumentException("RecordType must not be null");
        if (evolutionText == null || evolutionText.isBlank())
            throw new IllegalArgumentException("EvolutionText must not be blank");
        if (versionNumber < 1) throw new IllegalArgumentException("VersionNumber must be >= 1");
        if (signedAt == null) throw new IllegalArgumentException("SignedAt must not be null");
        if (createdAt == null) throw new IllegalArgumentException("CreatedAt must not be null");
    }

    /**
     * Factory method to create the first version of a new clinical record.
     *
     * @param patientId        the patient this record belongs to
     * @param clinicalCenterId the tenant where this record is created
     * @param doctorId         the signing doctor
     * @param recordType       the type of clinical encounter
     * @param evolutionText    the clinical note content (will be encrypted before persistence)
     * @param digitalSignature the doctor's digital signature of this record
     * @return a new ClinicalRecord with version 1 and no previous version
     */
    public static ClinicalRecord createFirst(PatientId patientId, TenantId clinicalCenterId,
                                              DoctorId doctorId, RecordType recordType,
                                              String evolutionText, String digitalSignature) {
        Instant now = Instant.now();
        return new ClinicalRecord(
                ClinicalRecordId.generate(), patientId, clinicalCenterId, doctorId,
                recordType, evolutionText, 1, null,
                digitalSignature, now, now
        );
    }

    /**
     * Creates a new version of this clinical record (addendum or correction).
     * The current record becomes the previousVersionId of the new version.
     *
     * @param updatedText       the new or corrected evolution text
     * @param digitalSignature  the doctor's digital signature for the new version
     * @return a new ClinicalRecord with incremented version number
     */
    public ClinicalRecord newVersion(String updatedText, String digitalSignature) {
        Instant now = Instant.now();
        return new ClinicalRecord(
                ClinicalRecordId.generate(), this.patientId, this.clinicalCenterId,
                this.doctorId, this.recordType, updatedText,
                this.versionNumber + 1, this.recordId,
                digitalSignature, now, now
        );
    }

    /**
     * Determines if this record is the first version in its chain.
     *
     * @return true if no previous version exists
     */
    public boolean isFirstVersion() {
        return previousVersionId == null;
    }
}
