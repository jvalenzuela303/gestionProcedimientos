package com.bariatric.platform.domain.model.surgery;

import com.bariatric.platform.domain.model.shared.DoctorId;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.time.Instant;
import java.util.UUID;

/**
 * Domain aggregate representing a scheduled or completed bariatric surgical procedure.
 *
 * <p>A Surgery ties together:
 * <ul>
 *   <li>A patient (who must have SURGERY_SCHEDULED lifecycle stage)</li>
 *   <li>A surgeon (DoctorId) who must be assigned to the clinical center</li>
 *   <li>An operating room slot (operatingRoomId + scheduledAt)</li>
 *   <li>A daily capacity slot within the clinical center's limit</li>
 * </ul>
 *
 * <p>Capacity enforcement: each clinical center configures a {@code maxDailySurgeries}
 * limit. The {@link com.bariatric.platform.domain.service.SurgeryCapacityService} must
 * verify available capacity before a Surgery can be created.
 *
 * // COMPLIANCE: HIPAA - Surgery records linked to patient identity through PatientId only
 */
public record Surgery(

        /** Unique identifier for this surgery aggregate. */
        SurgeryId id,

        /**
         * The patient undergoing the procedure.
         * Must be in SURGERY_SCHEDULED lifecycle stage for a new surgery.
         */
        PatientId patientId,

        /**
         * The clinical center (tenant) where the surgery takes place.
         * Used for capacity management and multi-tenancy isolation.
         */
        TenantId clinicalCenterId,

        /**
         * The surgeon performing the procedure.
         * Must be assigned to the clinical center at the time of scheduling.
         */
        DoctorId surgeonId,

        /** Timestamp when the surgery is scheduled to begin (or began). UTC. */
        Instant scheduledAt,

        /** The type of bariatric procedure to be performed. */
        SurgeryType surgeryType,

        /** Current lifecycle status of the surgery. */
        SurgeryStatus status,

        /**
         * UUID of the operating room where the surgery will take place.
         * Combined with scheduledAt, uniquely identifies an OR slot.
         */
        UUID operatingRoomId,

        /**
         * The numeric capacity slot consumed by this surgery in the daily limit.
         * For standard procedures this is 1. Revision surgeries may count as 2
         * due to their extended OR time.
         */
        int capacitySlot,

        /** Timestamp when this surgery record was created. UTC. */
        Instant createdAt,

        /** UUID of the user who created this surgery booking. */
        UUID createdBy

) {

    /**
     * Canonical constructor with validation.
     */
    public Surgery {
        if (id == null) throw new IllegalArgumentException("SurgeryId must not be null");
        if (patientId == null) throw new IllegalArgumentException("PatientId must not be null");
        if (clinicalCenterId == null) throw new IllegalArgumentException("ClinicalCenterId must not be null");
        if (surgeonId == null) throw new IllegalArgumentException("SurgeonId must not be null");
        if (scheduledAt == null) throw new IllegalArgumentException("ScheduledAt must not be null");
        if (surgeryType == null) throw new IllegalArgumentException("SurgeryType must not be null");
        if (status == null) throw new IllegalArgumentException("SurgeryStatus must not be null");
        if (operatingRoomId == null) throw new IllegalArgumentException("OperatingRoomId must not be null");
        if (capacitySlot < 1) throw new IllegalArgumentException("CapacitySlot must be at least 1");
        if (createdAt == null) throw new IllegalArgumentException("CreatedAt must not be null");
        if (createdBy == null) throw new IllegalArgumentException("CreatedBy must not be null");
    }

    /**
     * Factory method to create a new surgery booking with SCHEDULED status.
     *
     * @param patientId       the patient for whom surgery is booked
     * @param clinicalCenterId the tenant/center where surgery occurs
     * @param surgeonId       the assigned surgeon
     * @param scheduledAt     the planned start time
     * @param surgeryType     the type of procedure
     * @param operatingRoomId the allocated operating room
     * @param createdBy       the user creating the booking
     * @return a new Surgery with SCHEDULED status
     */
    public static Surgery schedule(PatientId patientId, TenantId clinicalCenterId,
                                   DoctorId surgeonId, Instant scheduledAt,
                                   SurgeryType surgeryType, UUID operatingRoomId,
                                   UUID createdBy) {
        // Revision surgeries consume 2 capacity slots due to extended OR time
        int slots = surgeryType == SurgeryType.REVISION ? 2 : 1;
        return new Surgery(
                SurgeryId.generate(), patientId, clinicalCenterId, surgeonId,
                scheduledAt, surgeryType, SurgeryStatus.SCHEDULED,
                operatingRoomId, slots, Instant.now(), createdBy
        );
    }

    /**
     * Creates a new Surgery with updated status, validating the transition is permitted.
     *
     * @param newStatus the target status
     * @return a new Surgery instance with the updated status
     * @throws IllegalStateException if the status transition is not valid
     */
    public Surgery withStatus(SurgeryStatus newStatus) {
        if (!SurgeryStatus.isValidTransition(this.status, newStatus)) {
            throw new IllegalStateException(
                    String.format("Invalid surgery status transition: %s -> %s", this.status, newStatus));
        }
        return new Surgery(
                this.id, this.patientId, this.clinicalCenterId, this.surgeonId,
                this.scheduledAt, this.surgeryType, newStatus,
                this.operatingRoomId, this.capacitySlot, this.createdAt, this.createdBy
        );
    }

    /**
     * Determines if this surgery is in a terminal state (no further transitions allowed).
     *
     * @return true if surgery is COMPLETED or CANCELLED
     */
    public boolean isTerminal() {
        return this.status == SurgeryStatus.COMPLETED || this.status == SurgeryStatus.CANCELLED;
    }
}
