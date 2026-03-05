package com.bariatric.platform.application.dto.request;

import com.bariatric.platform.domain.model.appointment.AppointmentType;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

import java.time.Instant;

/**
 * Request DTO for scheduling a new clinical appointment.
 *
 * <p>All fields are validated at the controller boundary before the use case is invoked.
 * The {@code patientId} and {@code doctorId} are synthetic UUIDs (non-PHI).
 *
 * // COMPLIANCE: HIPAA — No PHI in this DTO; patientId is a synthetic identifier
 */
public record ScheduleAppointmentRequest(

        /**
         * The patient's synthetic UUID for whom the appointment is being scheduled.
         * // SECURITY: This is a synthetic ID, not PHI
         */
        @NotBlank(message = "patientId is required")
        String patientId,

        /**
         * The doctor's synthetic UUID who will conduct the appointment.
         * // SECURITY: Synthetic identifier — not PHI
         */
        @NotBlank(message = "doctorId is required")
        String doctorId,

        /**
         * The planned start time of the appointment in UTC.
         * Must be a future timestamp.
         */
        @NotNull(message = "scheduledAt is required")
        Instant scheduledAt,

        /**
         * The clinical type of consultation being scheduled.
         * Drives protocol checklist requirements.
         */
        @NotNull(message = "type is required")
        AppointmentType type,

        /**
         * Optional booking notes added by the scheduling staff.
         * May contain clinical context — do not log.
         */
        String notes

) {
}
