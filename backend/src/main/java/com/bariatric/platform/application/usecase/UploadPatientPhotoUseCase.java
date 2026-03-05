package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.response.PatientPhotoResponse;
import com.bariatric.platform.domain.model.shared.TenantId;
import org.springframework.web.multipart.MultipartFile;

import java.util.UUID;

/**
 * Inbound use-case port for uploading a bariatric progress photo.
 *
 * <p>Handles the complete upload pipeline: file integrity verification via SHA-256,
 * filesystem persistence, and metadata storage. The use case enforces that every
 * uploaded file is tamper-evidenced (hash verified) before being accepted.
 *
 * <p>Photos are a clinically significant data type — they provide objective visual
 * evidence of body composition change across the bariatric lifecycle and are used
 * in outcome reporting and patient motivation programs.
 */
public interface UploadPatientPhotoUseCase {

    /**
     * Receives a progress photo upload, verifies its integrity, persists the file,
     * and stores the metadata.
     *
     * @param patientId       UUID of the patient this photo belongs to
     * @param file            the multipart file (JPEG binary)
     * @param photoType       the angle string: FRONT, SIDE, or BACK
     * @param sha256Hash      SHA-256 hex digest computed by the client before upload
     * @param takenAt         ISO-8601 UTC timestamp of when the photo was taken on the device
     * @param lifecycleStage  the bariatric lifecycle stage label
     * @param weightKgAtTime  patient weight at photo time in kg (nullable)
     * @param tenantId        the clinical center scope for tenant isolation
     * @return the persisted photo metadata as a response DTO (no file path exposed)
     * @throws IllegalArgumentException if photoType is invalid, file is empty,
     *                                  or SHA-256 hash does not match the received bytes
     */
    PatientPhotoResponse upload(UUID patientId,
                                MultipartFile file,
                                String photoType,
                                String sha256Hash,
                                String takenAt,
                                String lifecycleStage,
                                Double weightKgAtTime,
                                TenantId tenantId);
}
