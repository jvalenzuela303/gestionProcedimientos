package com.bariatric.platform.application.dto.request;

import jakarta.validation.constraints.NotNull;

import java.time.LocalDate;
import java.util.UUID;

/**
 * Request DTO for assigning a doctor to a clinical center.
 *
 * <p>A doctor can be assigned to multiple centers. The assignment has an effective
 * date range — {@code effectiveTo} may be null to indicate an indefinite assignment.
 * Active assignments determine the centers the doctor can access and the tenants
 * their JWT token can represent.
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.308(a)(4) - Access control:
 *               Doctor-center assignments are the primary access control boundary
 */
public record AssignDoctorToCenterRequest(

        /** The clinical center UUID to assign the doctor to. Must exist. */
        @NotNull(message = "Center ID is required")
        UUID centerId,

        /**
         * The date from which the assignment becomes effective.
         * Typically today or a future date.
         */
        @NotNull(message = "Effective from date is required")
        LocalDate effectiveFrom,

        /**
         * Optional date when the assignment expires.
         * Null indicates an indefinite (ongoing) assignment.
         * When set, the doctor loses access to this center after this date.
         */
        LocalDate effectiveTo

) {
}
