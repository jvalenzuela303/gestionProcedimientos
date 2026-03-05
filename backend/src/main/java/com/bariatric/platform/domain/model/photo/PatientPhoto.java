package com.bariatric.platform.domain.model.photo;

import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.time.Instant;

/**
 * Domain record representing a progress photo taken during the bariatric lifecycle.
 *
 * <p>Progress photography is a standard clinical tool in bariatric programs. Photos are
 * taken at defined lifecycle stages (pre-operative, 1 month, 3 months, 6 months, 1 year,
 * 2 years) and from three angles (FRONT, SIDE, BACK). Comparing photos across stages
 * provides objective evidence of body composition change and motivates patient adherence.
 *
 * <p>Photos are stored on the server filesystem; this record holds only metadata.
 * The actual file path is maintained internally but never exposed via API responses
 * to prevent server path disclosure.
 *
 * <p>The {@code sha256Hash} field is used for file integrity verification: the client
 * computes a SHA-256 digest of the JPEG before upload, and the server verifies that the
 * received bytes produce the same digest. This catches transmission corruption.
 *
 * <p>This is a pure Java 21 record — no Spring or JPA annotations.
 *
 * // COMPLIANCE: HIPAA — photos are PHI; linked to patient only via synthetic PatientId.
 *               storedFilePath is never returned in API responses.
 * // COMPLIANCE: GDPR Art. 17 — deletion via filesystem removal + record deletion
 *               satisfies right-to-erasure for photographic PHI.
 */
public record PatientPhoto(

        /** Unique synthetic identifier for this photo record. */
        PatientPhotoId id,

        /** The patient this photo belongs to. */
        PatientId patientId,

        /** The clinical center (tenant) that owns this record. */
        TenantId clinicalCenterId,

        /** The standardized angle of this photo (FRONT, SIDE, BACK). */
        PhotoType photoType,

        /**
         * Absolute path on the server filesystem where the JPEG file is stored.
         *
         * // SECURITY: NEVER expose this field in API responses — reveals server path structure.
         */
        String storedFilePath,

        /** Original filename as uploaded by the client device. */
        String originalFilename,

        /**
         * SHA-256 hex digest of the JPEG file bytes.
         * Verified server-side at upload time to ensure file integrity.
         *
         * // SECURITY: Hash is of file content only — no PII in the hash input
         */
        String sha256Hash,

        /** Size of the stored JPEG file in bytes. */
        long fileSizeBytes,

        /**
         * UTC timestamp when the photo was physically taken on the client device.
         * May differ from {@code uploadedAt} when photos are uploaded in batch
         * or after being taken offline.
         */
        Instant takenAt,

        /**
         * The bariatric lifecycle stage at which this photo was taken.
         * Examples: preOperative, oneMonth, threeMonths, sixMonths, oneYear, twoYears.
         */
        String lifecycleStage,

        /**
         * The patient's weight in kilograms at the time the photo was taken.
         * Nullable — patient may not have a recorded weight for every photo session.
         * Correlating weight with photos provides a quantitative companion to the
         * qualitative visual record.
         */
        Double weightKgAtTime,

        /** UTC timestamp when the photo was uploaded to the server. */
        Instant uploadedAt

) {

    /**
     * Canonical constructor — validates required business invariants.
     */
    public PatientPhoto {
        if (id == null) throw new IllegalArgumentException("PatientPhotoId must not be null");
        if (patientId == null) throw new IllegalArgumentException("PatientId must not be null");
        if (clinicalCenterId == null) throw new IllegalArgumentException("ClinicalCenterId must not be null");
        if (photoType == null) throw new IllegalArgumentException("PhotoType must not be null");
        if (storedFilePath == null || storedFilePath.isBlank()) {
            throw new IllegalArgumentException("StoredFilePath must not be blank");
        }
        if (sha256Hash == null || sha256Hash.isBlank()) {
            throw new IllegalArgumentException("SHA-256 hash must not be blank");
        }
        if (fileSizeBytes <= 0) {
            throw new IllegalArgumentException("FileSizeBytes must be greater than zero");
        }
        if (takenAt == null) throw new IllegalArgumentException("TakenAt must not be null");
        if (uploadedAt == null) throw new IllegalArgumentException("UploadedAt must not be null");
    }

    /**
     * Factory method for uploading a new progress photo.
     *
     * <p>Creates a new PatientPhoto with a generated ID and the current UTC timestamp
     * as {@code uploadedAt}. All integrity-verified metadata from the upload pipeline
     * is passed directly through.
     *
     * @param patientId        the patient the photo belongs to
     * @param tenantId         the clinical center (tenant) that owns this record
     * @param photoType        the standardized angle (FRONT, SIDE, BACK)
     * @param storedFilePath   absolute path on the server filesystem where the file was saved
     * @param originalFilename the filename as provided by the client
     * @param sha256Hash       SHA-256 hex digest verified against the received bytes
     * @param fileSizeBytes    size of the stored file in bytes
     * @param takenAt          UTC timestamp when the photo was taken on the device
     * @param lifecycleStage   the bariatric lifecycle stage label
     * @param weightKgAtTime   patient weight at photo time (nullable)
     * @return a new PatientPhoto with a generated ID and current upload timestamp
     */
    public static PatientPhoto upload(PatientId patientId,
                                      TenantId tenantId,
                                      PhotoType photoType,
                                      String storedFilePath,
                                      String originalFilename,
                                      String sha256Hash,
                                      long fileSizeBytes,
                                      Instant takenAt,
                                      String lifecycleStage,
                                      Double weightKgAtTime) {
        return new PatientPhoto(
                PatientPhotoId.generate(),
                patientId,
                tenantId,
                photoType,
                storedFilePath,
                originalFilename,
                sha256Hash,
                fileSizeBytes,
                takenAt,
                lifecycleStage,
                weightKgAtTime,
                Instant.now()
        );
    }
}
