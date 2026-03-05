package com.bariatric.platform.domain.event;

import com.bariatric.platform.domain.model.shared.TenantId;

import java.time.Instant;
import java.util.UUID;

/**
 * Domain event raised when a clinical appointment is successfully scheduled.
 *
 * <p>Published after the Appointment aggregate is persisted. Listeners notify
 * both the patient and the doctor of the new appointment without coupling the
 * scheduling interactor to the notification infrastructure.
 *
 * <p>The event carries only synthetic identifiers — no PHI.
 *
 * // COMPLIANCE: HIPAA — No PII or PHI in this record; only UUIDs and clinical metadata
 */
public record AppointmentScheduledEvent(

        /** The persisted appointment's synthetic UUID. */
        UUID appointmentId,

        /**
         * The user_id of the patient for whom the appointment was booked.
         * Used to route the in-app notification to the correct patient account.
         */
        UUID patientUserId,

        /**
         * The user_id of the doctor who will conduct the appointment.
         * Doctors ARE platform users, so this is their users.id.
         */
        UUID doctorUserId,

        /** The clinical center (tenant) hosting the appointment. */
        TenantId tenantId,

        /** The UTC timestamp when the appointment is scheduled to begin. */
        Instant startTime,

        /** The display name of the appointment type (e.g., "CLINICAL_REVIEW"). */
        String appointmentTypeName

) {
}
