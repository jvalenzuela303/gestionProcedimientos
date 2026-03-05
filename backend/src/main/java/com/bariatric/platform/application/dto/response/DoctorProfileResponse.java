package com.bariatric.platform.application.dto.response;

import java.util.List;

/**
 * Response DTO for doctor profile data, including center assignments.
 *
 * <p>Used by the admin management interface to display and manage doctor accounts
 * and their multi-center assignments. Contains no patient PHI — only the doctor's
 * own profile information and the centers they are assigned to.
 *
 * // COMPLIANCE: HIPAA — Doctor credentials (email) are platform administration data,
 *               not clinical PHI. Handled per GDPR Art. 6(1)(b) (contract execution).
 */
public record DoctorProfileResponse(

        /** The doctor's user UUID. */
        String id,

        /** The doctor's login email / username. */
        String email,

        /** Display name shown in the clinical interface. */
        String displayName,

        /** Medical specialty. */
        String specialty,

        /** Whether the account is active and can log in. */
        boolean isActive,

        /** All clinical center assignments for this doctor. */
        List<CenterAssignmentInfo> centers

) {

    /**
     * Summary of a single doctor-center assignment.
     */
    public record CenterAssignmentInfo(

            /** The clinical center's UUID. */
            String centerId,

            /** The clinical center's display name. */
            String centerName,

            /** Whether this assignment is currently active. */
            boolean isActive,

            /** ISO date string for when the assignment became effective. */
            String effectiveFrom,

            /**
             * ISO date string for when the assignment expires.
             * Null if the assignment is indefinite.
             */
            String effectiveTo

    ) {
    }
}
