package com.bariatric.platform.application.dto.response;

import com.bariatric.platform.domain.model.appointment.AppointmentStatus;
import com.bariatric.platform.domain.model.appointment.AppointmentType;

import java.time.Instant;

/**
 * Response DTO for appointment data.
 *
 * <p>Contains no PHI — only synthetic identifiers and clinical scheduling metadata.
 * Safe to include in API responses and clinical dashboards.
 *
 * // SECURITY: This DTO is safe to log — no PHI fields
 * // COMPLIANCE: HIPAA - Contains only synthetic identifiers and appointment metadata
 */
public record AppointmentResponse(

        /** The appointment's synthetic UUID identifier. */
        String appointmentId,

        /** The patient's synthetic UUID. */
        String patientId,

        /** The clinical center UUID (tenant). */
        String clinicalCenterId,

        /** The doctor's synthetic UUID. */
        String doctorId,

        /** The type of clinical consultation. */
        AppointmentType appointmentType,

        /** Human-readable clinical display name for the appointment type. */
        String appointmentTypeDisplayName,

        /** Scheduled start time of the appointment (UTC). */
        Instant startTime,

        /** Scheduled end time of the appointment (UTC). */
        Instant endTime,

        /** Current lifecycle status of the appointment. */
        AppointmentStatus status,

        /**
         * Optional notes — may contain clinical context.
         * // SECURITY: Do not log; may contain clinical observations
         */
        String notes,

        /** Timestamp when the appointment was created. */
        Instant createdAt

) {
}
