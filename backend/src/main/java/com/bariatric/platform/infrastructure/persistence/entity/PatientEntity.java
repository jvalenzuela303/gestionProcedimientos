package com.bariatric.platform.infrastructure.persistence.entity;

import com.bariatric.platform.domain.model.patient.PatientLifecycleStage;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

/**
 * JPA entity for patient persistence. This is a pure infrastructure concern.
 *
 * <p>All PII columns store vault tokens, not plaintext values. The actual data
 * lives in the tokenization vault.
 *
 * <p>The candidacy_status and candidacy_reason columns store the flattened
 * representation of the sealed domain type for persistence.
 *
 * // COMPLIANCE: HIPAA - All *_token columns contain vault tokens, not PHI
 * // COMPLIANCE: GDPR Art. 32 - Security of processing: PII stored as tokens only
 */
@Entity
@Table(name = "patients")
public class PatientEntity {

    @Id
    @Column(name = "id", updatable = false, nullable = false)
    private UUID id;

    /**
     * Tenant discriminator — must be included in all queries.
     * // SECURITY: Never query this table without including clinical_center_id filter
     */
    @Column(name = "clinical_center_id", nullable = false)
    private UUID clinicalCenterId;

    // ===== TOKENIZED PII COLUMNS =====
    // COMPLIANCE: HIPAA - These are vault token references, NOT plaintext PII

    @Column(name = "name_token", nullable = false)
    private String nameToken;

    @Column(name = "date_of_birth_token", nullable = false)
    private String dateOfBirthToken;

    @Column(name = "phone_token", nullable = false)
    private String phoneToken;

    @Column(name = "email_token", nullable = false)
    private String emailToken;

    @Column(name = "national_id_token", nullable = false)
    private String nationalIdToken;

    @Column(name = "address_token")
    private String addressToken;

    // ===== ANTHROPOMETRIC DATA =====

    @Column(name = "weight_kg", nullable = false, precision = 7, scale = 2)
    private BigDecimal weightKg;

    @Column(name = "height_cm", nullable = false, precision = 6, scale = 2)
    private BigDecimal heightCm;

    // ===== COMORBIDITIES (stored as comma-separated ICD-10 codes) =====

    @Column(name = "comorbidity_codes", length = 500)
    private String comorbidityCodes;

    // ===== MEDICAL HISTORY =====

    /**
     * Allergies stored as a JSON array of free-text strings.
     * Example: ["Penicilina","Látex"]
     */
    @Column(name = "allergies_json", columnDefinition = "TEXT")
    private String allergiesJson;

    /**
     * Previous surgeries stored as a JSON array of free-text strings.
     * Example: ["Apendicectomía","Colecistectomía"]
     */
    @Column(name = "previous_surgeries_json", columnDefinition = "TEXT")
    private String previousSurgeriesJson;

    /**
     * Previous weight-loss treatments stored as pipe-separated strings.
     * Example: "Dieta hipocalórica||Orlistat 1 año||Balón intragástrico"
     * // NON-PHI: treatment names are clinical identifiers, not personal data.
     */
    @Column(name = "previous_treatments_text", columnDefinition = "TEXT")
    private String previousTreatmentsText;

    // ===== LINKED USER ACCOUNT =====
    // Links the patient record to the app user for PATIENT role self-service (GET /me).
    // Nullable: patients registered by doctors may not have a linked user account yet.
    // updatable = false: the domain Patient aggregate does NOT carry userId, so any
    // call to PatientRepositoryAdapter.save() would otherwise overwrite this FK with NULL.
    // Once set (during patient creation or admin linkage), it must never be cleared.
    @Column(name = "user_id", updatable = false)
    private UUID userId;

    // ===== ASSIGNED DOCTOR =====

    @Column(name = "assigned_doctor_id")
    private UUID assignedDoctorId;

    // ===== CANDIDACY STATUS =====

    @Column(name = "candidacy_status", length = 20)
    private String candidacyStatus;

    @Column(name = "candidacy_reason", length = 2000)
    private String candidacyReason;

    @Column(name = "candidacy_pending_items", columnDefinition = "TEXT")
    private String candidacyPendingItems;

    // ===== LIFECYCLE =====

    @Enumerated(EnumType.STRING)
    @Column(name = "lifecycle_stage", nullable = false, length = 50)
    private PatientLifecycleStage lifecycleStage;

    // ===== CONSENT =====

    @Column(name = "consent_at")
    private Instant consentAt;

    @Column(name = "consent_ip_hash", length = 64)
    private String consentIpHash;

    @Column(name = "consent_document_version", length = 50)
    private String consentDocumentVersion;

    @Column(name = "consent_esignature_hash", length = 64)
    private String consentESignatureHash;

    @Column(name = "consent_ai_training")
    private boolean consentAiTraining;

    @Column(name = "consent_research")
    private boolean consentResearch;

    // ===== AUDIT METADATA =====

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @Column(name = "updated_at")
    private Instant updatedAt;

    @Column(name = "created_by", nullable = false, updatable = false)
    private UUID createdBy;

    @Column(name = "updated_by")
    private UUID updatedBy;

    // ===== CONSTRUCTORS =====

    public PatientEntity() {
        // Required by JPA
    }

    // ===== GETTERS AND SETTERS =====

    public UUID getId() { return id; }
    public void setId(UUID id) { this.id = id; }

    public UUID getClinicalCenterId() { return clinicalCenterId; }
    public void setClinicalCenterId(UUID clinicalCenterId) { this.clinicalCenterId = clinicalCenterId; }

    public String getNameToken() { return nameToken; }
    public void setNameToken(String nameToken) { this.nameToken = nameToken; }

    public String getDateOfBirthToken() { return dateOfBirthToken; }
    public void setDateOfBirthToken(String dateOfBirthToken) { this.dateOfBirthToken = dateOfBirthToken; }

    public String getPhoneToken() { return phoneToken; }
    public void setPhoneToken(String phoneToken) { this.phoneToken = phoneToken; }

    public String getEmailToken() { return emailToken; }
    public void setEmailToken(String emailToken) { this.emailToken = emailToken; }

    public String getNationalIdToken() { return nationalIdToken; }
    public void setNationalIdToken(String nationalIdToken) { this.nationalIdToken = nationalIdToken; }

    public String getAddressToken() { return addressToken; }
    public void setAddressToken(String addressToken) { this.addressToken = addressToken; }

    public BigDecimal getWeightKg() { return weightKg; }
    public void setWeightKg(BigDecimal weightKg) { this.weightKg = weightKg; }

    public BigDecimal getHeightCm() { return heightCm; }
    public void setHeightCm(BigDecimal heightCm) { this.heightCm = heightCm; }

    public String getComorbidityCodes() { return comorbidityCodes; }
    public void setComorbidityCodes(String comorbidityCodes) { this.comorbidityCodes = comorbidityCodes; }

    public String getAllergiesJson() { return allergiesJson; }
    public void setAllergiesJson(String allergiesJson) { this.allergiesJson = allergiesJson; }

    public String getPreviousSurgeriesJson() { return previousSurgeriesJson; }
    public void setPreviousSurgeriesJson(String previousSurgeriesJson) { this.previousSurgeriesJson = previousSurgeriesJson; }

    public String getCandidacyStatus() { return candidacyStatus; }
    public void setCandidacyStatus(String candidacyStatus) { this.candidacyStatus = candidacyStatus; }

    public String getCandidacyReason() { return candidacyReason; }
    public void setCandidacyReason(String candidacyReason) { this.candidacyReason = candidacyReason; }

    public String getCandidacyPendingItems() { return candidacyPendingItems; }
    public void setCandidacyPendingItems(String candidacyPendingItems) { this.candidacyPendingItems = candidacyPendingItems; }

    public PatientLifecycleStage getLifecycleStage() { return lifecycleStage; }
    public void setLifecycleStage(PatientLifecycleStage lifecycleStage) { this.lifecycleStage = lifecycleStage; }

    public Instant getConsentAt() { return consentAt; }
    public void setConsentAt(Instant consentAt) { this.consentAt = consentAt; }

    public String getConsentIpHash() { return consentIpHash; }
    public void setConsentIpHash(String consentIpHash) { this.consentIpHash = consentIpHash; }

    public String getConsentDocumentVersion() { return consentDocumentVersion; }
    public void setConsentDocumentVersion(String consentDocumentVersion) { this.consentDocumentVersion = consentDocumentVersion; }

    public String getConsentESignatureHash() { return consentESignatureHash; }
    public void setConsentESignatureHash(String consentESignatureHash) { this.consentESignatureHash = consentESignatureHash; }

    public boolean isConsentAiTraining() { return consentAiTraining; }
    public void setConsentAiTraining(boolean consentAiTraining) { this.consentAiTraining = consentAiTraining; }

    public boolean isConsentResearch() { return consentResearch; }
    public void setConsentResearch(boolean consentResearch) { this.consentResearch = consentResearch; }

    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }

    public Instant getUpdatedAt() { return updatedAt; }
    public void setUpdatedAt(Instant updatedAt) { this.updatedAt = updatedAt; }

    public UUID getCreatedBy() { return createdBy; }
    public void setCreatedBy(UUID createdBy) { this.createdBy = createdBy; }

    public UUID getUpdatedBy() { return updatedBy; }
    public void setUpdatedBy(UUID updatedBy) { this.updatedBy = updatedBy; }

    public String getPreviousTreatmentsText() { return previousTreatmentsText; }
    public void setPreviousTreatmentsText(String previousTreatmentsText) { this.previousTreatmentsText = previousTreatmentsText; }

    public UUID getUserId() { return userId; }
    public void setUserId(UUID userId) { this.userId = userId; }

    public UUID getAssignedDoctorId() { return assignedDoctorId; }
    public void setAssignedDoctorId(UUID assignedDoctorId) { this.assignedDoctorId = assignedDoctorId; }
}
