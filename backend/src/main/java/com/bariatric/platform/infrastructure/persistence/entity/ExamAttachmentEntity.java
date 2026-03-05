package com.bariatric.platform.infrastructure.persistence.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.Instant;
import java.util.UUID;

/**
 * JPA entity for exam attachment metadata persistence.
 *
 * <p>Stores metadata for diagnostic files (PDFs, DICOM, images) attached to
 * clinical record versions. The actual files are on the server filesystem;
 * storedFilePath is used only for internal file operations and never returned
 * in API responses.
 *
 * <p>This table is append-only in clinical use — attachments are not updated after
 * upload. Deletions are only performed to support GDPR right-to-erasure.
 *
 * // COMPLIANCE: HIPAA — no PHI in columns; patient and record referenced via synthetic UUIDs
 * // SECURITY: storedFilePath column exists for server-side file management only
 */
@Entity
@Table(name = "exam_attachments")
public class ExamAttachmentEntity {

    @Id
    @Column(name = "id", updatable = false, nullable = false)
    private UUID id;

    @Column(name = "clinical_record_id", nullable = false)
    private UUID clinicalRecordId;

    @Column(name = "patient_id", nullable = false)
    private UUID patientId;

    @Column(name = "clinical_center_id", nullable = false)
    private UUID clinicalCenterId;

    @Column(name = "file_type", nullable = false, length = 20)
    private String fileType;

    @Column(name = "original_filename", nullable = false, length = 255)
    private String originalFilename;

    /**
     * Absolute server filesystem path to the stored file.
     * // SECURITY: Never include this field in JSON API responses
     */
    @Column(name = "stored_file_path", nullable = false, columnDefinition = "TEXT")
    private String storedFilePath;

    @Column(name = "sha256_hash", nullable = false, length = 64)
    private String sha256Hash;

    @Column(name = "file_size_bytes", nullable = false)
    private long fileSizeBytes;

    @Column(name = "uploaded_at", nullable = false)
    private Instant uploadedAt;

    /**
     * User ID of the clinician who uploaded this attachment.
     * // COMPLIANCE: HIPAA §164.312(b) — audit trail: clinician who uploaded each file
     */
    @Column(name = "uploaded_by", nullable = false)
    private UUID uploadedBy;

    public ExamAttachmentEntity() {}

    public UUID getId() { return id; }
    public void setId(UUID id) { this.id = id; }

    public UUID getClinicalRecordId() { return clinicalRecordId; }
    public void setClinicalRecordId(UUID clinicalRecordId) { this.clinicalRecordId = clinicalRecordId; }

    public UUID getPatientId() { return patientId; }
    public void setPatientId(UUID patientId) { this.patientId = patientId; }

    public UUID getClinicalCenterId() { return clinicalCenterId; }
    public void setClinicalCenterId(UUID clinicalCenterId) { this.clinicalCenterId = clinicalCenterId; }

    public String getFileType() { return fileType; }
    public void setFileType(String fileType) { this.fileType = fileType; }

    public String getOriginalFilename() { return originalFilename; }
    public void setOriginalFilename(String originalFilename) { this.originalFilename = originalFilename; }

    public String getStoredFilePath() { return storedFilePath; }
    public void setStoredFilePath(String storedFilePath) { this.storedFilePath = storedFilePath; }

    public String getSha256Hash() { return sha256Hash; }
    public void setSha256Hash(String sha256Hash) { this.sha256Hash = sha256Hash; }

    public long getFileSizeBytes() { return fileSizeBytes; }
    public void setFileSizeBytes(long fileSizeBytes) { this.fileSizeBytes = fileSizeBytes; }

    public Instant getUploadedAt() { return uploadedAt; }
    public void setUploadedAt(Instant uploadedAt) { this.uploadedAt = uploadedAt; }

    public UUID getUploadedBy() { return uploadedBy; }
    public void setUploadedBy(UUID uploadedBy) { this.uploadedBy = uploadedBy; }
}
