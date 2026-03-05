package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.request.ScheduleAppointmentRequest;
import com.bariatric.platform.application.dto.response.AppointmentResponse;

/**
 * Inbound port for scheduling a clinical appointment.
 *
 * <p>Orchestrates conflict detection, domain object creation, and persistence.
 * The interactor enforces double-booking prevention within the same doctor's schedule.
 *
 * // COMPLIANCE: HIPAA — Appointment scheduling is audited; appointment records are PHI-adjacent
 */
public interface ScheduleAppointmentUseCase {

    /**
     * Schedules a new clinical appointment within the authenticated clinical center.
     *
     * @param request the appointment scheduling request data
     * @return the response DTO for the newly created appointment
     */
    AppointmentResponse schedule(ScheduleAppointmentRequest request);
}
