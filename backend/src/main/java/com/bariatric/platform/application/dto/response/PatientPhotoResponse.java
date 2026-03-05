package com.bariatric.platform.application.dto.response;

import java.time.Instant;
import java.util.UUID;

/**
 * API response DTO for patient progress photo metadata.
 *
 * <p>Contains all client-relevant fields for a photo record.
 * Critically, {@code storedFilePath} is intentionally excluded — server filesystem
 * paths are internal implementation details and must never be disclosed to clients.
 *
 * // SECURITY: storedFilePath is NOT present — prevents server path disclosure
 * // COMPLIANCE: HIPAA — no PHI; patient identified only by synthetic UUID
 *
 * @param id              the photo's unique identifier
 * @param patientId       the patient this photo belongs to
 * @param photoType       the standardized angle: FRONT, SIDE, or BACK
 * @param sha256Hash      SHA-256 hex digest of the file for client-side integrity verification
 * @param fileSizeBytes   size of the stored file in bytes
 * @param takenAt         UTC timestamp when the photo was physically taken on the device
 * @param lifecycleStage  the bariatric lifecycle stage label
 * @param weightKgAtTime  patient weight in kg at the time of the photo (nullable)
 * @param uploadedAt      UTC timestamp when the photo was uploaded to the server
 */
public record PatientPhotoResponse(
        UUID id,
        UUID patientId,
        String photoType,
        String sha256Hash,
        long fileSizeBytes,
        Instant takenAt,
        String lifecycleStage,
        Double weightKgAtTime,
        Instant uploadedAt
) {}
