package com.bariatric.platform.application.dto.response;

import java.time.Instant;
import java.util.UUID;

/**
 * API response DTO for exam attachment metadata.
 *
 * <p>Contains all client-relevant fields for an attachment record.
 * {@code storedFilePath} is intentionally excluded — server filesystem paths are
 * internal implementation details and must never be disclosed to clients.
 *
 * // SECURITY: storedFilePath is NOT present — prevents server path disclosure
 * // COMPLIANCE: HIPAA — no PHI; patient and record identified only by synthetic UUIDs
 *
 * @param id               the attachment's unique identifier
 * @param clinicalRecordId the clinical record version this attachment supports
 * @param patientId        the patient this attachment belongs to
 * @param fileType         the type of file: PDF, DICOM, IMAGE, or OTHER
 * @param originalFilename the filename as provided by the uploading clinician
 * @param sha256Hash       SHA-256 hex digest of the file for client-side integrity verification
 * @param fileSizeBytes    size of the stored file in bytes
 * @param uploadedAt       UTC timestamp when the file was uploaded
 * @param uploadedBy       user ID of the clinician who uploaded the file
 */
public record ExamAttachmentResponse(
        UUID id,
        UUID clinicalRecordId,
        UUID patientId,
        String fileType,
        String originalFilename,
        String sha256Hash,
        long fileSizeBytes,
        Instant uploadedAt,
        UUID uploadedBy
) {}
