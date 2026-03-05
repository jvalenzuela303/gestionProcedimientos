package com.bariatric.platform.infrastructure.persistence.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

/**
 * JPA entity for patient progress photo metadata persistence.
 *
 * <p>Stores the metadata for progress photos taken during the bariatric lifecycle.
 * The actual JPEG files are stored on the server filesystem; this entity references
 * them via {@code storedFilePath} which is used only for file operations and is
 * never returned in API responses.
 *
 * <p>No PHI is stored in this table — the patient is referenced only by synthetic UUID.
 * Clinical photo content (the files themselves) is protected by OS-level filesystem
 * permissions.
 *
 * // COMPLIANCE: HIPAA — no PHI in columns; patientId is synthetic UUID only
 * // SECURITY: storedFilePath column exists for server-side file management only
 */
@Entity
@Table(name = "patient_photos")
public class PatientPhotoEntity {

    @Id
    @Column(name = "id", updatable = false, nullable = false)
    private UUID id;

    @Column(name = "patient_id", nullable = false)
    private UUID patientId;

    @Column(name = "clinical_center_id", nullable = false)
    private UUID clinicalCenterId;

    @Column(name = "photo_type", nullable = false, length = 20)
    private String photoType;

    /**
     * Absolute server filesystem path to the stored JPEG file.
     * // SECURITY: Never include this field in JSON API responses
     */
    @Column(name = "stored_file_path", nullable = false, columnDefinition = "TEXT")
    private String storedFilePath;

    @Column(name = "original_filename", length = 255)
    private String originalFilename;

    @Column(name = "sha256_hash", nullable = false, length = 64)
    private String sha256Hash;

    @Column(name = "file_size_bytes", nullable = false)
    private long fileSizeBytes;

    @Column(name = "taken_at", nullable = false)
    private Instant takenAt;

    @Column(name = "lifecycle_stage", length = 50)
    private String lifecycleStage;

    @Column(name = "weight_kg_at_time", precision = 5, scale = 2)
    private BigDecimal weightKgAtTime;

    @Column(name = "uploaded_at", nullable = false)
    private Instant uploadedAt;

    public PatientPhotoEntity() {}

    public UUID getId() { return id; }
    public void setId(UUID id) { this.id = id; }

    public UUID getPatientId() { return patientId; }
    public void setPatientId(UUID patientId) { this.patientId = patientId; }

    public UUID getClinicalCenterId() { return clinicalCenterId; }
    public void setClinicalCenterId(UUID clinicalCenterId) { this.clinicalCenterId = clinicalCenterId; }

    public String getPhotoType() { return photoType; }
    public void setPhotoType(String photoType) { this.photoType = photoType; }

    public String getStoredFilePath() { return storedFilePath; }
    public void setStoredFilePath(String storedFilePath) { this.storedFilePath = storedFilePath; }

    public String getOriginalFilename() { return originalFilename; }
    public void setOriginalFilename(String originalFilename) { this.originalFilename = originalFilename; }

    public String getSha256Hash() { return sha256Hash; }
    public void setSha256Hash(String sha256Hash) { this.sha256Hash = sha256Hash; }

    public long getFileSizeBytes() { return fileSizeBytes; }
    public void setFileSizeBytes(long fileSizeBytes) { this.fileSizeBytes = fileSizeBytes; }

    public Instant getTakenAt() { return takenAt; }
    public void setTakenAt(Instant takenAt) { this.takenAt = takenAt; }

    public String getLifecycleStage() { return lifecycleStage; }
    public void setLifecycleStage(String lifecycleStage) { this.lifecycleStage = lifecycleStage; }

    public BigDecimal getWeightKgAtTime() { return weightKgAtTime; }
    public void setWeightKgAtTime(BigDecimal weightKgAtTime) { this.weightKgAtTime = weightKgAtTime; }

    public Instant getUploadedAt() { return uploadedAt; }
    public void setUploadedAt(Instant uploadedAt) { this.uploadedAt = uploadedAt; }
}
