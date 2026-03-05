package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.response.ExamAttachmentResponse;
import com.bariatric.platform.application.usecase.UploadExamAttachmentUseCase;
import com.bariatric.platform.domain.model.record.AttachmentFileType;
import com.bariatric.platform.domain.model.record.ClinicalRecordId;
import com.bariatric.platform.domain.model.record.ExamAttachment;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.ExamAttachmentRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.HexFormat;
import java.util.UUID;

/**
 * Interactor implementing the {@link UploadExamAttachmentUseCase}.
 *
 * <p>Orchestrates the complete exam attachment upload pipeline:
 * <ol>
 *   <li>Validates the fileType enum value</li>
 *   <li>Validates that the file is not empty</li>
 *   <li>Computes SHA-256 of received bytes to produce a tamper-evident digest</li>
 *   <li>Creates the target directory tree: {base}/{patientId}/{clinicalRecordId}/</li>
 *   <li>Writes the file to disk preserving the original filename (sanitized)</li>
 *   <li>Persists the attachment metadata via the repository port</li>
 *   <li>Returns the metadata DTO (never the file path)</li>
 * </ol>
 *
 * <p>Unlike the photo upload, the SHA-256 is computed server-side and stored as a
 * tamper-evidence fingerprint. No client-provided hash is compared because clinical
 * staff uploading from desktop systems may not have a client that pre-computes hashes.
 * The stored hash allows future integrity audits.
 *
 * // COMPLIANCE: HIPAA §164.312(e)(2)(ii) — transmission security and integrity:
 *               SHA-256 fingerprint stored for audit; files stored outside web root
 * // SECURITY: Files are stored outside the web root; no direct URL serving
 */
@Service
public class UploadExamAttachmentInteractor implements UploadExamAttachmentUseCase {

    private static final Logger log = LoggerFactory.getLogger(UploadExamAttachmentInteractor.class);

    // SECURITY: Base path is configurable and defaults to a non-web-accessible location
    @Value("${bariatric.uploads.attachments-base-path:/tmp/bariatric-uploads/attachments}")
    private String attachmentsBasePath;

    private final ExamAttachmentRepository examAttachmentRepository;

    public UploadExamAttachmentInteractor(ExamAttachmentRepository examAttachmentRepository) {
        this.examAttachmentRepository = examAttachmentRepository;
    }

    @Override
    @Transactional
    public ExamAttachmentResponse upload(UUID clinicalRecordId,
                                         UUID patientId,
                                         MultipartFile file,
                                         String fileType,
                                         UUID uploadedBy,
                                         TenantId tenantId) {

        // Step 1: Validate fileType enum
        AttachmentFileType resolvedFileType;
        try {
            resolvedFileType = AttachmentFileType.valueOf(fileType.toUpperCase());
        } catch (IllegalArgumentException e) {
            throw new IllegalArgumentException(
                    "Invalid fileType '" + fileType + "'. Accepted values: PDF, DICOM, IMAGE, OTHER");
        }

        // Step 2: Validate file is not empty
        if (file == null || file.isEmpty()) {
            throw new IllegalArgumentException("Uploaded file must not be empty");
        }

        // Step 3: Read file bytes and compute SHA-256 integrity fingerprint
        byte[] fileBytes;
        try {
            fileBytes = file.getBytes();
        } catch (IOException e) {
            throw new IllegalStateException("Failed to read uploaded file bytes", e);
        }

        // SECURITY: SHA-256 computed server-side — stored as tamper-evidence for clinical docs
        String computedHash = computeSha256Hex(fileBytes);

        // Step 4: Determine storage directory
        // Structure: {basePath}/{patientId}/{clinicalRecordId}/
        Path targetDir = Paths.get(attachmentsBasePath,
                patientId.toString(),
                clinicalRecordId.toString());

        // Step 5: Create directories if they do not exist
        try {
            Files.createDirectories(targetDir);
        } catch (IOException e) {
            throw new IllegalStateException(
                    "Failed to create attachment storage directory: " + targetDir, e);
        }

        // Step 6: Write file to disk
        // Filename: {UUID}_{sanitizedOriginalFilename} — prevents path traversal via filename
        String uniqueFileId = UUID.randomUUID().toString();
        String originalFilename = file.getOriginalFilename() != null
                ? file.getOriginalFilename()
                : "attachment";
        // SECURITY: Sanitize filename — strip path separators and dangerous characters
        String safeOriginalFilename = originalFilename.replaceAll("[^a-zA-Z0-9._\\-]", "_");
        String storedFilename = uniqueFileId + "_" + safeOriginalFilename;
        Path targetFile = targetDir.resolve(storedFilename);

        try {
            Files.write(targetFile, fileBytes);
        } catch (IOException e) {
            throw new IllegalStateException("Failed to write attachment file to disk: " + targetFile, e);
        }

        log.info("Attachment file saved — patientId={}, recordId={}, type={}, bytes={}",
                patientId, clinicalRecordId, resolvedFileType.name(), fileBytes.length);

        // Step 7: Persist metadata via domain repository port
        ExamAttachment attachment = ExamAttachment.upload(
                ClinicalRecordId.of(clinicalRecordId),
                PatientId.of(patientId),
                tenantId,
                resolvedFileType,
                originalFilename,
                targetFile.toAbsolutePath().toString(),
                computedHash,
                fileBytes.length,
                uploadedBy
        );

        ExamAttachment saved = examAttachmentRepository.save(attachment);

        // Step 8: Map to response DTO — storedFilePath intentionally excluded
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
     * Maps a domain ExamAttachment record to the API response DTO.
     * storedFilePath is intentionally excluded from the response.
     *
     * // SECURITY: storedFilePath never included — prevents server path disclosure
     */
    private ExamAttachmentResponse toResponse(ExamAttachment attachment) {
        return new ExamAttachmentResponse(
                attachment.id().value(),
                attachment.clinicalRecordId().value(),
                attachment.patientId().value(),
                attachment.fileType().name(),
                attachment.originalFilename(),
                attachment.sha256Hash(),
                attachment.fileSizeBytes(),
                attachment.uploadedAt(),
                attachment.uploadedBy()
        );
    }
}
