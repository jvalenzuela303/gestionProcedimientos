package com.bariatric.platform.domain.model.appointment;

import java.util.UUID;

/**
 * Strongly-typed identity for a clinical Appointment in the bariatric domain.
 *
 * <p>Using a distinct record wrapper prevents AppointmentId from being accidentally
 * passed where a PatientId, SurgeryId, or DoctorId is expected.
 *
 * // COMPLIANCE: HIPAA — AppointmentId is a synthetic identifier, contains no PHI
 */
public record AppointmentId(UUID value) {

    /**
     * Canonical constructor — validates that the UUID is not null.
     */
    public AppointmentId {
        if (value == null) {
            throw new IllegalArgumentException("AppointmentId value must not be null");
        }
    }

    /**
     * Generates a new random AppointmentId for a new appointment.
     *
     * @return a new AppointmentId backed by a random UUID
     */
    public static AppointmentId generate() {
        return new AppointmentId(UUID.randomUUID());
    }

    /**
     * Reconstructs an AppointmentId from a persisted UUID.
     *
     * @param value the UUID
     * @return an AppointmentId instance
     */
    public static AppointmentId of(UUID value) {
        return new AppointmentId(value);
    }

    /**
     * Reconstructs an AppointmentId from a persisted UUID string.
     *
     * @param value the UUID string representation
     * @return an AppointmentId instance
     */
    public static AppointmentId of(String value) {
        return new AppointmentId(UUID.fromString(value));
    }

    @Override
    public String toString() {
        return value.toString();
    }
}
