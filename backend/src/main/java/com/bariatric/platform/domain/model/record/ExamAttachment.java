package com.bariatric.platform.domain.model.record;

import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.time.Instant;
import java.util.UUID;

/**
 * Domain record representing a diagnostic file attached to a clinical record version.
 *
 * <p>In bariatric clinical workflows, each clinical record version may reference one or
 * more supporting documents: lab results, radiology reports, endoscopy images, dietary
 * assessments, or psychological evaluations. These attachments are immutable once uploaded —
 * they represent the evidential basis for the clinical decision documented in the record.
 *
 * <p>Files are stored on the server filesystem; this record holds only the metadata.
 * The {@code storedFilePath} is maintained internally for file operations but is never
 * returned in API responses to prevent server path disclosure.
 *
 * <p>SHA-256 integrity verification is enforced at upload time: the server computes the
 * digest of the received bytes and compares it against the client-provided hash.
 *
 * <p>This is a pure Java 21 record — no Spring or JPA annotations.
 *
 * // COMPLIANCE: HIPAA — attachments are PHI; linked to patients and clinical records
 *               only via synthetic UUIDs. PHI in files is protected at the OS level
 *               by filesystem permissions restricting access to the application user.
 * // COMPLIANCE: GDPR Art. 17 — right-to-erasure fulfilled by deleting both the
 *               filesystem file and this metadata record.
 */
public record ExamAttachment(

        /** Unique synthetic identifier for this attachment. */
        AttachmentId id,

        /** The clinical record version this attachment supports. */
        ClinicalRecordId clinicalRecordId,

        /** The patient whose clinical record this attachment belongs to. */
        PatientId patientId,

        /** The clinical center (tenant) that owns this record. */
        TenantId clinicalCenterId,

        /** The type of file (PDF, DICOM, IMAGE, OTHER). */
        AttachmentFileType fileType,

        /** Original filename as provided by the uploading clinician. */
        String originalFilename,

        /**
         * Absolute path on the server filesystem where the file is stored.
         *
         * // SECURITY: NEVER expose this field in API responses — reveals server path structure.
         */
        String storedFilePath,

        /**
         * SHA-256 hex digest of the file bytes.
         * Verified server-side at upload time to ensure file integrity.
         *
         * // SECURITY: Hash is of file content only — provides tamper-evidence for clinical docs
         */
        String sha256Hash,

        /** Size of the stored file in bytes. */
        long fileSizeBytes,

        /** UTC timestamp when the file was uploaded to the server. */
        Instant uploadedAt,

        /**
         * User ID (UUID) of the clinician who performed the upload.
         * Provides an audit trail linking every attachment to the responsible clinician.
         * This field satisfies HIPAA workforce activity audit requirements.
         *
         * // COMPLIANCE: HIPAA §164.312(b) — audit controls: user who uploaded each file
         */
        UUID uploadedBy

) {

    /**
     * Canonical constructor — validates required business invariants.
     */
    public ExamAttachment {
        if (id == null) throw new IllegalArgumentException("AttachmentId must not be null");
        if (clinicalRecordId == null) throw new IllegalArgumentException("ClinicalRecordId must not be null");
        if (patientId == null) throw new IllegalArgumentException("PatientId must not be null");
        if (clinicalCenterId == null) throw new IllegalArgumentException("ClinicalCenterId must not be null");
        if (fileType == null) throw new IllegalArgumentException("FileType must not be null");
        if (originalFilename == null || originalFilename.isBlank()) {
            throw new IllegalArgumentException("OriginalFilename must not be blank");
        }
        if (storedFilePath == null || storedFilePath.isBlank()) {
            throw new IllegalArgumentException("StoredFilePath must not be blank");
        }
        if (sha256Hash == null || sha256Hash.isBlank()) {
            throw new IllegalArgumentException("SHA-256 hash must not be blank");
        }
        if (fileSizeBytes <= 0) {
            throw new IllegalArgumentException("FileSizeBytes must be greater than zero");
        }
        if (uploadedAt == null) throw new IllegalArgumentException("UploadedAt must not be null");
        if (uploadedBy == null) throw new IllegalArgumentException("UploadedBy must not be null");
    }

    /**
     * Factory method for attaching a diagnostic file to a clinical record.
     *
     * <p>Creates a new ExamAttachment with a generated ID and the current UTC timestamp
     * as {@code uploadedAt}. All integrity-verified metadata from the upload pipeline
     * is passed directly through.
     *
     * @param clinicalRecordId the clinical record version this attachment supports
     * @param patientId        the patient this attachment belongs to
     * @param tenantId         the clinical center (tenant)
     * @param fileType         the type of file (PDF, DICOM, IMAGE, OTHER)
     * @param originalFilename the filename as provided by the uploading clinician
     * @param storedFilePath   absolute path on the server filesystem where the file was saved
     * @param sha256Hash       SHA-256 hex digest verified against the received bytes
     * @param fileSizeBytes    size of the stored file in bytes
     * @param uploadedBy       user ID of the clinician who performed the upload
     * @return a new ExamAttachment with a generated ID and current upload timestamp
     */
    public static ExamAttachment upload(ClinicalRecordId clinicalRecordId,
                                        PatientId patientId,
                                        TenantId tenantId,
                                        AttachmentFileType fileType,
                                        String originalFilename,
                                        String storedFilePath,
                                        String sha256Hash,
                                        long fileSizeBytes,
                                        UUID uploadedBy) {
        return new ExamAttachment(
                AttachmentId.generate(),
                clinicalRecordId,
                patientId,
                tenantId,
                fileType,
                originalFilename,
                storedFilePath,
                sha256Hash,
                fileSizeBytes,
                Instant.now(),
                uploadedBy
        );
    }
}
