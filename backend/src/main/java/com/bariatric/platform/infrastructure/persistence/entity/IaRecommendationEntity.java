package com.bariatric.platform.infrastructure.persistence.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;
import org.hibernate.annotations.TenantId;

import java.time.Instant;
import java.util.UUID;

/**
 * JPA entity for persisting AI-generated clinical recommendations.
 *
 * <p>This entity maps to the {@code ia_recommendations} table. It is an append-only
 * store: once created, only the {@code reviewed_by_doctor}, {@code doctor_notes},
 * and {@code reviewed_at} columns may be updated. The persistence adapter enforces
 * this constraint by using a targeted update query rather than a full entity merge.
 *
 * <p>The {@code clinical_center_id} column serves as both the multi-tenancy discriminator
 * (via Hibernate's {@code @TenantId}) and a foreign key to the clinical center. All
 * repository queries must include this column in their WHERE clause.
 *
 * // COMPLIANCE: HIPAA §164.312(b) - Audit controls: this table is append-only and
 *                partitioned by month in production for performance. No rows are deleted.
 * // SECURITY: raw_output column is stored as TEXT. Access is restricted at the
 *              PostgreSQL RLS level to the treating physician's tenant.
 */
@Entity
@Table(
        name = "ia_recommendations",
        indexes = {
                @Index(name = "idx_ia_recs_tenant_patient",
                        columnList = "clinical_center_id, patient_id"),
                @Index(name = "idx_ia_recs_tenant_pending",
                        columnList = "clinical_center_id, reviewed_by_doctor"),
                @Index(name = "idx_ia_recs_generated_at",
                        columnList = "generated_at")
        }
)
public class IaRecommendationEntity {

    @Id
    @Column(name = "recommendation_id", nullable = false, updatable = false)
    private UUID recommendationId;

    @Column(name = "patient_id", nullable = false, updatable = false)
    private UUID patientId;

    // SECURITY: Hibernate @TenantId populates this from TenantContext (ThreadLocal).
    //           This is the mandatory multi-tenancy discriminator for all queries.
    @TenantId
    @Column(name = "clinical_center_id", nullable = false, updatable = false)
    private UUID clinicalCenterId;

    @Column(name = "doctor_id", nullable = false, updatable = false)
    private UUID doctorId;

    @Column(name = "model_version", nullable = false, updatable = false, length = 100)
    private String modelVersion;

    // SECURITY: Only the hash of the prompt is stored — never the raw prompt text
    @Column(name = "prompt_hash", updatable = false, length = 64)
    private String promptHash;

    // COMPLIANCE: HIPAA - raw AI output restricted to physician access only
    @Column(name = "raw_output", nullable = false, updatable = false, columnDefinition = "TEXT")
    private String rawOutput;

    @Enumerated(EnumType.STRING)
    @Column(name = "clinical_classification", nullable = false, updatable = false, length = 50)
    private ClinicalClassificationJpa clinicalClassification;

    @Column(name = "confidence", nullable = false, updatable = false)
    private double confidence;

    // Mutable fields — the only columns that may be updated after initial insert
    @Column(name = "reviewed_by_doctor", nullable = false)
    private boolean reviewedByDoctor;

    @Column(name = "doctor_notes", columnDefinition = "TEXT")
    private String doctorNotes;

    @Column(name = "generated_at", nullable = false, updatable = false)
    private Instant generatedAt;

    @Column(name = "reviewed_at")
    private Instant reviewedAt;

    /**
     * JPA clinical classification enum matching the domain {@code ClinicalClassification}.
     * Defined as a nested type to keep the entity self-contained.
     */
    public enum ClinicalClassificationJpa {
        SURGICAL_CANDIDACY,
        POSTOP_RISK_DETECTION,
        DROPOUT_RISK,
        CLINICAL_SUMMARY,
        GAMIFICATION_GOALS
    }

    // -------------------------------------------------------------------------
    // JPA-required no-args constructor
    // -------------------------------------------------------------------------
    public IaRecommendationEntity() {}

    // -------------------------------------------------------------------------
    // Getters and setters
    // -------------------------------------------------------------------------

    public UUID getRecommendationId() { return recommendationId; }
    public void setRecommendationId(UUID recommendationId) { this.recommendationId = recommendationId; }

    public UUID getPatientId() { return patientId; }
    public void setPatientId(UUID patientId) { this.patientId = patientId; }

    public UUID getClinicalCenterId() { return clinicalCenterId; }
    public void setClinicalCenterId(UUID clinicalCenterId) { this.clinicalCenterId = clinicalCenterId; }

    public UUID getDoctorId() { return doctorId; }
    public void setDoctorId(UUID doctorId) { this.doctorId = doctorId; }

    public String getModelVersion() { return modelVersion; }
    public void setModelVersion(String modelVersion) { this.modelVersion = modelVersion; }

    public String getPromptHash() { return promptHash; }
    public void setPromptHash(String promptHash) { this.promptHash = promptHash; }

    public String getRawOutput() { return rawOutput; }
    public void setRawOutput(String rawOutput) { this.rawOutput = rawOutput; }

    public ClinicalClassificationJpa getClinicalClassification() { return clinicalClassification; }
    public void setClinicalClassification(ClinicalClassificationJpa clinicalClassification) {
        this.clinicalClassification = clinicalClassification;
    }

    public double getConfidence() { return confidence; }
    public void setConfidence(double confidence) { this.confidence = confidence; }

    public boolean isReviewedByDoctor() { return reviewedByDoctor; }
    public void setReviewedByDoctor(boolean reviewedByDoctor) { this.reviewedByDoctor = reviewedByDoctor; }

    public String getDoctorNotes() { return doctorNotes; }
    public void setDoctorNotes(String doctorNotes) { this.doctorNotes = doctorNotes; }

    public Instant getGeneratedAt() { return generatedAt; }
    public void setGeneratedAt(Instant generatedAt) { this.generatedAt = generatedAt; }

    public Instant getReviewedAt() { return reviewedAt; }
    public void setReviewedAt(Instant reviewedAt) { this.reviewedAt = reviewedAt; }
}
