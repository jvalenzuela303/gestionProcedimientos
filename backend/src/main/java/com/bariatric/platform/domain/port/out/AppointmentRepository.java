package com.bariatric.platform.domain.port.out;

import com.bariatric.platform.domain.model.appointment.Appointment;
import com.bariatric.platform.domain.model.appointment.AppointmentId;
import com.bariatric.platform.domain.model.shared.DoctorId;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.time.Instant;
import java.util.List;
import java.util.Optional;

/**
 * Output port for appointment (agenda/schedule) persistence operations.
 *
 * <p>Appointments represent scheduled clinical visits (consultations, follow-ups, etc.)
 * as opposed to Surgeries which represent OR-scheduled procedures.
 *
 * <p>All operations are scoped to a tenant (clinical center).
 *
 * // SECURITY: All query methods must include clinicalCenterId — tenant isolation mandatory
 * // COMPLIANCE: HIPAA - Appointment records are PHI-adjacent; never query without tenant scope
 */
public interface AppointmentRepository {

    /**
     * Persists a new appointment or updates an existing one.
     *
     * @param appointment the domain appointment aggregate to persist
     * @return the persisted appointment (with any infrastructure-layer fields populated)
     */
    Appointment save(Appointment appointment);

    /**
     * Finds an appointment by its UUID within a tenant.
     *
     * @param appointmentId    the appointment's synthetic identifier
     * @param clinicalCenterId the tenant scope — MANDATORY
     * @return Optional containing the appointment if found in this tenant
     */
    Optional<Appointment> findById(AppointmentId appointmentId, TenantId clinicalCenterId);

    /**
     * Finds all appointments for a doctor on a specific date range within a clinical center.
     *
     * @param doctorId         the doctor's identifier
     * @param clinicalCenterId the tenant scope — MANDATORY
     * @param from             start of the time range (inclusive)
     * @param to               end of the time range (exclusive)
     * @return list of appointments for this doctor within the time range
     */
    List<Appointment> findByDoctorAndTimeRange(DoctorId doctorId, TenantId clinicalCenterId,
                                                Instant from, Instant to);

    /**
     * Finds all appointments for a specific patient within a clinical center.
     *
     * @param patientId        the patient's identifier
     * @param clinicalCenterId the tenant scope — MANDATORY
     * @return list of appointments for this patient, ordered by startTime descending
     */
    List<Appointment> findByPatientId(PatientId patientId, TenantId clinicalCenterId);

    /**
     * Finds appointments for a patient within a specific time range.
     * Used for patient self-service history views with date filtering.
     *
     * @param patientId        the patient's identifier
     * @param clinicalCenterId the tenant scope — MANDATORY
     * @param from             start of the time range (inclusive), null means no lower bound
     * @param to               end of the time range (exclusive), null means no upper bound
     * @return list of appointments for this patient in the given range
     */
    List<Appointment> findByPatientIdAndTimeRange(PatientId patientId, TenantId clinicalCenterId,
                                                   Instant from, Instant to);

    /**
     * Checks if a doctor has an appointment conflict at a specific time slot.
     * Used to prevent double-booking of a doctor's schedule.
     *
     * @param doctorId         the doctor to check
     * @param clinicalCenterId the tenant scope — MANDATORY
     * @param startTime        the requested start time
     * @param endTime          the requested end time
     * @return true if there is a conflicting SCHEDULED appointment
     */
    boolean hasConflict(DoctorId doctorId, TenantId clinicalCenterId,
                        Instant startTime, Instant endTime);
}
