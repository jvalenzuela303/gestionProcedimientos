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
 * JPA entity representing a gamification points event for a bariatric patient.
 *
 * <p>Each row in {@code points_program} represents a single engagement event
 * that awarded points. The table is append-only: points are never deducted or
 * deleted, reflecting the behavioral reinforcement principle that earned
 * achievements should not be revoked.
 *
 * <p>The cumulative total is maintained in a dedicated {@code total_points} column
 * on the same record for the patient's current session for fast reads, but can
 * always be recomputed from the event history for audit purposes.
 *
 * // COMPLIANCE: GDPR Art. 5(1)(e) - Storage limitation: engagement event records
 *                are retained for the duration of the patient's active program plus
 *                5 years for medico-legal purposes per the clinical center's retention policy.
 */
@Entity
@Table(
        name = "points_program",
        indexes = {
                @Index(name = "idx_points_tenant_patient",
                        columnList = "clinical_center_id, patient_id"),
                @Index(name = "idx_points_event_type",
                        columnList = "event_type"),
                @Index(name = "idx_points_awarded_at",
                        columnList = "awarded_at")
        }
)
public class PointsProgramEntity {

    @Id
    @Column(name = "event_id", nullable = false, updatable = false)
    private UUID eventId;

    @Column(name = "patient_id", nullable = false, updatable = false)
    private UUID patientId;

    // SECURITY: TenantId discriminator — mandatory for all tenant-scoped queries
    @TenantId
    @Column(name = "clinical_center_id", nullable = false, updatable = false)
    private UUID clinicalCenterId;

    @Enumerated(EnumType.STRING)
    @Column(name = "event_type", nullable = false, updatable = false, length = 50)
    private GamificationEventJpa eventType;

    @Column(name = "points_awarded", nullable = false, updatable = false)
    private int pointsAwarded;

    @Column(name = "total_points_after", nullable = false, updatable = false)
    private int totalPointsAfter;

    @Column(name = "tier_before", length = 30, updatable = false)
    private String tierBefore;

    @Column(name = "tier_after", length = 30, updatable = false)
    private String tierAfter;

    @Column(name = "tier_advanced", nullable = false, updatable = false)
    private boolean tierAdvanced;

    @Column(name = "reference_id", updatable = false)
    private UUID referenceId; // ID of appointment, photo, milestone, etc. that triggered this event

    @Column(name = "awarded_at", nullable = false, updatable = false)
    private Instant awardedAt;

    @Column(name = "awarded_by", updatable = false)
    private UUID awardedBy; // doctor or system UUID that registered the event

    /**
     * JPA gamification event enum matching the domain {@code GamificationEvent}.
     */
    public enum GamificationEventJpa {
        CHECK_IN,
        PHOTO_SUBMISSION,
        MILESTONE_COMPLETION,
        APPOINTMENT_ATTENDED
    }

    // -------------------------------------------------------------------------
    // JPA-required no-args constructor
    // -------------------------------------------------------------------------
    public PointsProgramEntity() {}

    // -------------------------------------------------------------------------
    // Getters and setters
    // -------------------------------------------------------------------------

    public UUID getEventId() { return eventId; }
    public void setEventId(UUID eventId) { this.eventId = eventId; }

    public UUID getPatientId() { return patientId; }
    public void setPatientId(UUID patientId) { this.patientId = patientId; }

    public UUID getClinicalCenterId() { return clinicalCenterId; }
    public void setClinicalCenterId(UUID clinicalCenterId) { this.clinicalCenterId = clinicalCenterId; }

    public GamificationEventJpa getEventType() { return eventType; }
    public void setEventType(GamificationEventJpa eventType) { this.eventType = eventType; }

    public int getPointsAwarded() { return pointsAwarded; }
    public void setPointsAwarded(int pointsAwarded) { this.pointsAwarded = pointsAwarded; }

    public int getTotalPointsAfter() { return totalPointsAfter; }
    public void setTotalPointsAfter(int totalPointsAfter) { this.totalPointsAfter = totalPointsAfter; }

    public String getTierBefore() { return tierBefore; }
    public void setTierBefore(String tierBefore) { this.tierBefore = tierBefore; }

    public String getTierAfter() { return tierAfter; }
    public void setTierAfter(String tierAfter) { this.tierAfter = tierAfter; }

    public boolean isTierAdvanced() { return tierAdvanced; }
    public void setTierAdvanced(boolean tierAdvanced) { this.tierAdvanced = tierAdvanced; }

    public UUID getReferenceId() { return referenceId; }
    public void setReferenceId(UUID referenceId) { this.referenceId = referenceId; }

    public Instant getAwardedAt() { return awardedAt; }
    public void setAwardedAt(Instant awardedAt) { this.awardedAt = awardedAt; }

    public UUID getAwardedBy() { return awardedBy; }
    public void setAwardedBy(UUID awardedBy) { this.awardedBy = awardedBy; }
}
