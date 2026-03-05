package com.bariatric.platform.infrastructure.persistence.entity;

import com.bariatric.platform.domain.model.surgery.SurgeryStatus;
import com.bariatric.platform.domain.model.surgery.SurgeryType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;

import java.time.Instant;
import java.util.UUID;

/**
 * JPA entity for surgery persistence.
 *
 * <p>The unique constraint {@code (clinical_center_id, operating_room_id, scheduled_at)}
 * prevents OR double-booking at the database level as a last line of defense.
 *
 * // COMPLIANCE: HIPAA - Surgery records are PHI-adjacent; all queries must be tenant-scoped
 */
@Entity
@Table(name = "surgeries",
       uniqueConstraints = {
           @UniqueConstraint(
               name = "uk_surgery_or_slot",
               columnNames = {"clinical_center_id", "operating_room_id", "scheduled_at"}
           )
       })
public class SurgeryEntity {

    @Id
    @Column(name = "id", updatable = false, nullable = false)
    private UUID id;

    @Column(name = "patient_id", nullable = false)
    private UUID patientId;

    @Column(name = "clinical_center_id", nullable = false)
    private UUID clinicalCenterId;

    @Column(name = "surgeon_id", nullable = false)
    private UUID surgeonId;

    @Column(name = "scheduled_at", nullable = false)
    private Instant scheduledAt;

    @Enumerated(EnumType.STRING)
    @Column(name = "surgery_type", nullable = false, length = 20)
    private SurgeryType surgeryType;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false, length = 20)
    private SurgeryStatus status;

    @Column(name = "operating_room_id", nullable = false)
    private UUID operatingRoomId;

    @Column(name = "capacity_slot", nullable = false)
    private int capacitySlot;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @Column(name = "created_by", nullable = false, updatable = false)
    private UUID createdBy;

    @Column(name = "updated_at")
    private Instant updatedAt;

    public SurgeryEntity() {}

    public UUID getId() { return id; }
    public void setId(UUID id) { this.id = id; }

    public UUID getPatientId() { return patientId; }
    public void setPatientId(UUID patientId) { this.patientId = patientId; }

    public UUID getClinicalCenterId() { return clinicalCenterId; }
    public void setClinicalCenterId(UUID clinicalCenterId) { this.clinicalCenterId = clinicalCenterId; }

    public UUID getSurgeonId() { return surgeonId; }
    public void setSurgeonId(UUID surgeonId) { this.surgeonId = surgeonId; }

    public Instant getScheduledAt() { return scheduledAt; }
    public void setScheduledAt(Instant scheduledAt) { this.scheduledAt = scheduledAt; }

    public SurgeryType getSurgeryType() { return surgeryType; }
    public void setSurgeryType(SurgeryType surgeryType) { this.surgeryType = surgeryType; }

    public SurgeryStatus getStatus() { return status; }
    public void setStatus(SurgeryStatus status) { this.status = status; }

    public UUID getOperatingRoomId() { return operatingRoomId; }
    public void setOperatingRoomId(UUID operatingRoomId) { this.operatingRoomId = operatingRoomId; }

    public int getCapacitySlot() { return capacitySlot; }
    public void setCapacitySlot(int capacitySlot) { this.capacitySlot = capacitySlot; }

    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }

    public UUID getCreatedBy() { return createdBy; }
    public void setCreatedBy(UUID createdBy) { this.createdBy = createdBy; }

    public Instant getUpdatedAt() { return updatedAt; }
    public void setUpdatedAt(Instant updatedAt) { this.updatedAt = updatedAt; }
}
