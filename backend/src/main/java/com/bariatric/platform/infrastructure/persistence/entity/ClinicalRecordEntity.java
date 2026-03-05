package com.bariatric.platform.infrastructure.persistence.entity;

import com.bariatric.platform.domain.model.record.RecordType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.Instant;
import java.util.UUID;

/**
 * JPA entity for clinical record persistence.
 *
 * <p>The evolution_text column stores encrypted content (AES-256-GCM).
 * Encryption/decryption is handled by the ClinicalRecordRepositoryAdapter.
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.312(a)(2)(iv) - Encryption of PHI at rest
 * // COMPLIANCE: evolution_text is ALWAYS encrypted before INSERT/UPDATE
 */
@Entity
@Table(name = "clinical_records")
public class ClinicalRecordEntity {

    @Id
    @Column(name = "id", updatable = false, nullable = false)
    private UUID id;

    @Column(name = "patient_id", nullable = false)
    private UUID patientId;

    @Column(name = "clinical_center_id", nullable = false)
    private UUID clinicalCenterId;

    @Column(name = "doctor_id", nullable = false)
    private UUID doctorId;

    @Enumerated(EnumType.STRING)
    @Column(name = "record_type", nullable = false, length = 30)
    private RecordType recordType;

    /**
     * Encrypted evolution text.
     * // SECURITY: This column ALWAYS contains AES-256-GCM encrypted ciphertext
     * // COMPLIANCE: HIPAA - PHI encrypted at rest
     */
    @Column(name = "evolution_text_encrypted", nullable = false, columnDefinition = "TEXT")
    private String evolutionTextEncrypted;

    @Column(name = "version_number", nullable = false)
    private int versionNumber;

    @Column(name = "previous_version_id")
    private UUID previousVersionId;

    @Column(name = "digital_signature", nullable = false, length = 1024)
    private String digitalSignature;

    @Column(name = "signed_at", nullable = false)
    private Instant signedAt;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    public ClinicalRecordEntity() {}

    public UUID getId() { return id; }
    public void setId(UUID id) { this.id = id; }

    public UUID getPatientId() { return patientId; }
    public void setPatientId(UUID patientId) { this.patientId = patientId; }

    public UUID getClinicalCenterId() { return clinicalCenterId; }
    public void setClinicalCenterId(UUID clinicalCenterId) { this.clinicalCenterId = clinicalCenterId; }

    public UUID getDoctorId() { return doctorId; }
    public void setDoctorId(UUID doctorId) { this.doctorId = doctorId; }

    public RecordType getRecordType() { return recordType; }
    public void setRecordType(RecordType recordType) { this.recordType = recordType; }

    public String getEvolutionTextEncrypted() { return evolutionTextEncrypted; }
    public void setEvolutionTextEncrypted(String evolutionTextEncrypted) { this.evolutionTextEncrypted = evolutionTextEncrypted; }

    public int getVersionNumber() { return versionNumber; }
    public void setVersionNumber(int versionNumber) { this.versionNumber = versionNumber; }

    public UUID getPreviousVersionId() { return previousVersionId; }
    public void setPreviousVersionId(UUID previousVersionId) { this.previousVersionId = previousVersionId; }

    public String getDigitalSignature() { return digitalSignature; }
    public void setDigitalSignature(String digitalSignature) { this.digitalSignature = digitalSignature; }

    public Instant getSignedAt() { return signedAt; }
    public void setSignedAt(Instant signedAt) { this.signedAt = signedAt; }

    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }
}
