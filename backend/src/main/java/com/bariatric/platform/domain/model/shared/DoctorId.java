package com.bariatric.platform.domain.model.shared;

import java.util.UUID;

/**
 * Strongly-typed identity for a Doctor (surgeon or specialist) in the bariatric domain.
 *
 * <p>In bariatric workflows, a doctor may belong to multiple clinical centers. The DoctorId
 * is always used in combination with a TenantId to scope operations correctly (scheduling,
 * record signing, capacity management). Using a distinct type prevents accidental mixing
 * with PatientId or SurgeryId in clinical code paths.
 */
public record DoctorId(UUID value) {

    /**
     * Canonical constructor — validates that the UUID is not null.
     */
    public DoctorId {
        if (value == null) {
            throw new IllegalArgumentException("DoctorId value must not be null");
        }
    }

    /**
     * Factory method to generate a new random DoctorId.
     *
     * @return a new DoctorId backed by a random UUID
     */
    public static DoctorId generate() {
        return new DoctorId(UUID.randomUUID());
    }

    /**
     * Reconstruct a DoctorId from a persisted UUID string.
     *
     * @param value the UUID string representation
     * @return a DoctorId instance
     */
    public static DoctorId of(String value) {
        return new DoctorId(UUID.fromString(value));
    }

    /**
     * Reconstruct a DoctorId from a persisted UUID.
     *
     * @param value the UUID
     * @return a DoctorId instance
     */
    public static DoctorId of(UUID value) {
        return new DoctorId(value);
    }

    @Override
    public String toString() {
        return value.toString();
    }
}
