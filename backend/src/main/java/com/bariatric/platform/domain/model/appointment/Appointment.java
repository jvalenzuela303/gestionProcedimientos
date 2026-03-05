package com.bariatric.platform.domain.model.appointment;

import com.bariatric.platform.domain.model.shared.DoctorId;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.time.Instant;
import java.util.UUID;

/**
 * Domain aggregate representing a scheduled clinical appointment in the bariatric pathway.
 *
 * <p>An Appointment is distinct from a Surgery: it represents a consultation visit
 * (clinical, nutritional, psychological, or anesthesia) rather than an OR procedure.
 * Appointments participate in the dropout risk model — missed appointments (NO_SHOW)
 * are a leading indicator of program abandonment.
 *
 * <p>This is a pure Java 21 record — no Spring or JPA annotations.
 * All fields are immutable. Use wither methods for state transitions.
 *
 * // COMPLIANCE: HIPAA — Appointment records are PHI-adjacent; linked to patients
 *               only via synthetic PatientId. No PII stored on this record.
 */
public record Appointment(

        /** Unique synthetic identifier for this appointment. */
        AppointmentId id,

        /** The patient for whom the appointment was booked. */
        PatientId patientId,

        /** The clinical center (tenant) hosting this appointment. */
        TenantId clinicalCenterId,

        /** The doctor or specialist conducting the appointment. */
        DoctorId doctorId,

        /** The clinical type of this appointment, driving protocol requirements. */
        AppointmentType appointmentType,

        /**
         * Scheduled start time of the appointment in UTC.
         * Combined with doctorId, used to detect double-booking.
         */
        Instant startTime,

        /** Scheduled end time of the appointment in UTC. Must be after startTime. */
        Instant endTime,

        /** Current lifecycle status of the appointment. */
        AppointmentStatus status,

        /**
         * Optional clinical notes added at booking or after the visit.
         * // SECURITY: notes may contain clinical observations — do not log
         */
        String notes,

        /** Timestamp when this appointment record was created. */
        Instant createdAt,

        /** UUID of the user who created this booking (doctor, admin, or coordinator). */
        UUID createdBy

) {

    /**
     * Canonical constructor — validates all required fields.
     */
    public Appointment {
        if (id == null) throw new IllegalArgumentException("AppointmentId must not be null");
        if (patientId == null) throw new IllegalArgumentException("PatientId must not be null");
        if (clinicalCenterId == null) throw new IllegalArgumentException("ClinicalCenterId must not be null");
        if (doctorId == null) throw new IllegalArgumentException("DoctorId must not be null");
        if (appointmentType == null) throw new IllegalArgumentException("AppointmentType must not be null");
        if (startTime == null) throw new IllegalArgumentException("StartTime must not be null");
        if (endTime == null) throw new IllegalArgumentException("EndTime must not be null");
        if (!endTime.isAfter(startTime)) {
            throw new IllegalArgumentException("EndTime must be after StartTime");
        }
        if (status == null) throw new IllegalArgumentException("AppointmentStatus must not be null");
        if (createdAt == null) throw new IllegalArgumentException("CreatedAt must not be null");
        if (createdBy == null) throw new IllegalArgumentException("CreatedBy must not be null");
    }

    /**
     * Factory method for scheduling a new appointment with SCHEDULED status.
     *
     * <p>The end time is automatically calculated as 1 hour after the start time
     * for standard appointments. This matches the typical clinical consultation slot.
     *
     * @param patientId        the patient for whom to book
     * @param clinicalCenterId the tenant/clinical center
     * @param doctorId         the attending specialist
     * @param startTime        the planned start time
     * @param appointmentType  the type of clinical consultation
     * @param notes            optional booking notes
     * @param createdBy        the user creating this booking
     * @return a new Appointment with SCHEDULED status
     */
    public static Appointment schedule(PatientId patientId,
                                        TenantId clinicalCenterId,
                                        DoctorId doctorId,
                                        Instant startTime,
                                        AppointmentType appointmentType,
                                        String notes,
                                        UUID createdBy) {
        // Default 1-hour slot for standard clinical consultations
        Instant endTime = startTime.plusSeconds(3600);
        return new Appointment(
                AppointmentId.generate(),
                patientId,
                clinicalCenterId,
                doctorId,
                appointmentType,
                startTime,
                endTime,
                AppointmentStatus.SCHEDULED,
                notes,
                Instant.now(),
                createdBy
        );
    }

    /**
     * Creates a new Appointment with an updated status, validating the transition.
     *
     * @param newStatus the target status
     * @return a new Appointment instance with the updated status
     * @throws IllegalStateException if the status transition is not valid
     */
    public Appointment withStatus(AppointmentStatus newStatus) {
        if (!AppointmentStatus.isValidTransition(this.status, newStatus)) {
            throw new IllegalStateException(
                    String.format("Invalid appointment status transition: %s -> %s",
                            this.status, newStatus));
        }
        return new Appointment(
                this.id, this.patientId, this.clinicalCenterId, this.doctorId,
                this.appointmentType, this.startTime, this.endTime,
                newStatus, this.notes, this.createdAt, this.createdBy
        );
    }

    /**
     * Determines if this appointment is in a terminal state
     * (COMPLETED, CANCELLED, or NO_SHOW).
     *
     * @return true if no further status transitions are possible
     */
    public boolean isTerminal() {
        return this.status == AppointmentStatus.COMPLETED
                || this.status == AppointmentStatus.CANCELLED
                || this.status == AppointmentStatus.NO_SHOW;
    }
}
