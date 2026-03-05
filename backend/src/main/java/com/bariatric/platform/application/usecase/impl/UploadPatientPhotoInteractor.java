package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.response.PatientPhotoResponse;
import com.bariatric.platform.application.usecase.UploadPatientPhotoUseCase;
import com.bariatric.platform.domain.model.photo.PatientPhoto;
import com.bariatric.platform.domain.model.photo.PhotoType;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.PatientPhotoRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Instant;
import java.util.HexFormat;
import java.util.UUID;

/**
 * Interactor implementing the {@link UploadPatientPhotoUseCase}.
 *
 * <p>Orchestrates the complete photo upload pipeline:
 * <ol>
 *   <li>Validates the photoType enum value</li>
 *   <li>Validates that the file is not empty</li>
 *   <li>Computes SHA-256 of received bytes and compares against client-provided hash
 *       to ensure transmission integrity</li>
 *   <li>Creates the target directory tree under the configured base path</li>
 *   <li>Writes the JPEG to disk with a stable, collision-free filename</li>
 *   <li>Persists the photo metadata via the repository port</li>
 *   <li>Returns the metadata DTO (never the file path)</li>
 * </ol>
 *
 * <p>The SHA-256 integrity check ensures that any corruption during HTTP multipart
 * transmission is detected before the file is persisted — protecting clinical image
 * quality for progress tracking.
 *
 * // COMPLIANCE: HIPAA §164.312(e)(2)(ii) — encryption and integrity: SHA-256 verification
 *               ensures file integrity; stored paths are never disclosed to clients
 * // SECURITY: Files are stored outside the web root; no direct URL serving
 */
@Service
public class UploadPatientPhotoInteractor implements UploadPatientPhotoUseCase {

    private static final Logger log = LoggerFactory.getLogger(UploadPatientPhotoInteractor.class);

    // SECURITY: Base path is configurable and defaults to a non-web-accessible location
    @Value("${bariatric.uploads.photos-base-path:/tmp/bariatric-uploads/photos}")
    private String photosBasePath;

    private final PatientPhotoRepository patientPhotoRepository;

    public UploadPatientPhotoInteractor(PatientPhotoRepository patientPhotoRepository) {
        this.patientPhotoRepository = patientPhotoRepository;
    }

    @Override
    @Transactional
    public PatientPhotoResponse upload(UUID patientId,
                                       MultipartFile file,
                                       String photoType,
                                       String sha256Hash,
                                       String takenAt,
                                       String lifecycleStage,
                                       Double weightKgAtTime,
                                       TenantId tenantId) {

        // Step 1: Validate photoType enum
        PhotoType resolvedPhotoType;
        try {
            resolvedPhotoType = PhotoType.valueOf(photoType.toUpperCase());
        } catch (IllegalArgumentException e) {
            throw new IllegalArgumentException(
                    "Invalid photoType '" + photoType + "'. Accepted values: FRONT, SIDE, BACK");
        }

        // Step 2: Validate file is not empty
        if (file == null || file.isEmpty()) {
            throw new IllegalArgumentException("Uploaded file must not be empty");
        }

        // Step 3: Read file bytes and compute SHA-256
        byte[] fileBytes;
        try {
            fileBytes = file.getBytes();
        } catch (IOException e) {
            throw new IllegalStateException("Failed to read uploaded file bytes", e);
        }

        // SECURITY: SHA-256 computed server-side from received bytes — client hash cannot be trusted alone
        String computedHash = computeSha256Hex(fileBytes);
        if (!computedHash.equalsIgnoreCase(sha256Hash)) {
            // SECURITY: Log the mismatch without revealing the actual hashes
            log.warn("SHA-256 hash mismatch for patient photo upload — patientId={}", patientId);
            throw new IllegalArgumentException(
                    "SHA-256 hash mismatch — file integrity check failed");
        }

        // Step 4: Parse takenAt timestamp
        Instant takenAtInstant;
        try {
            takenAtInstant = Instant.parse(takenAt);
        } catch (Exception e) {
            throw new IllegalArgumentException(
                    "Invalid takenAt format. Expected ISO-8601 UTC, e.g. 2025-06-15T10:30:00Z");
        }

        // Step 5: Determine storage directory
        // Structure: {basePath}/{patientId}/{lifecycleStage}/
        String safeLifecycleStage = (lifecycleStage != null && !lifecycleStage.isBlank())
                ? lifecycleStage.replaceAll("[^a-zA-Z0-9_\\-]", "_")
                : "unknown";
        Path targetDir = Paths.get(photosBasePath, patientId.toString(), safeLifecycleStage);

        // Step 6: Create directories if they do not exist
        try {
            Files.createDirectories(targetDir);
        } catch (IOException e) {
            throw new IllegalStateException("Failed to create photo storage directory: " + targetDir, e);
        }

        // Step 7: Write file to disk
        // Filename: {UUID}_{photoType}_{lifecycle}.jpg  — collision-free, deterministic
        String uniqueFileId = UUID.randomUUID().toString();
        String filename = uniqueFileId + "_" + resolvedPhotoType.name() + "_" + safeLifecycleStage + ".jpg";
        Path targetFile = targetDir.resolve(filename);

        try {
            Files.write(targetFile, fileBytes);
        } catch (IOException e) {
            throw new IllegalStateException("Failed to write photo file to disk: " + targetFile, e);
        }

        log.info("Photo file saved — patientId={}, stage={}, type={}, bytes={}",
                patientId, safeLifecycleStage, resolvedPhotoType.name(), fileBytes.length);

        // Step 8: Persist metadata via domain repository port
        PatientPhoto photo = PatientPhoto.upload(
                PatientId.of(patientId),
                tenantId,
                resolvedPhotoType,
                targetFile.toAbsolutePath().toString(),
                file.getOriginalFilename(),
                computedHash,
                fileBytes.length,
                takenAtInstant,
                lifecycleStage,
                weightKgAtTime
        );

        PatientPhoto saved = patientPhotoRepository.save(photo);

        // Step 9: Map to response DTO — storedFilePath intentionally excluded
        return toResponse(saved);
    }

    // ===== PRIVATE HELPERS =====

    /**
     * Computes the SHA-256 hex digest of the given byte array.
     *
     * // SECURITY: Uses standard JDK MessageDigest — no external library dependency
     *
     * @param bytes the file bytes to hash
     * @return lowercase hex string of the SHA-256 digest
     */
    private String computeSha256Hex(byte[] bytes) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hash = digest.digest(bytes);
            return HexFormat.of().formatHex(hash);
        } catch (NoSuchAlgorithmException e) {
            // SHA-256 is mandated by the JDK specification — this cannot happen
            throw new IllegalStateException("SHA-256 algorithm not available", e);
        }
    }

    /**
     * Maps a domain PatientPhoto record to the API response DTO.
     * storedFilePath is intentionally excluded from the response.
     *
     * // SECURITY: storedFilePath never included — prevents server path disclosure
     */
    private PatientPhotoResponse toResponse(PatientPhoto photo) {
        return new PatientPhotoResponse(
                photo.id().value(),
                photo.patientId().value(),
                photo.photoType().name(),
                photo.sha256Hash(),
                photo.fileSizeBytes(),
                photo.takenAt(),
                photo.lifecycleStage(),
                photo.weightKgAtTime(),
                photo.uploadedAt()
        );
    }
}
