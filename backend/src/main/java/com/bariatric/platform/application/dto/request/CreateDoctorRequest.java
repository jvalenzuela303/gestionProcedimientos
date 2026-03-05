package com.bariatric.platform.application.dto.request;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

import java.util.UUID;

/**
 * Request DTO for creating a new doctor user account.
 *
 * <p>Only ADMIN users can invoke the create-doctor endpoint. The password
 * provided here is immediately hashed with BCrypt (cost 12) by the interactor
 * — it is never stored in plaintext.
 *
 * // SECURITY: Password is single-use creation credential — enforce reset on first login
 * // COMPLIANCE: HIPAA 45 CFR §164.312(d) - Person authentication: unique credentials per user
 */
public record CreateDoctorRequest(

        /**
         * Email address that serves as the doctor's login username.
         * Must be unique across the platform.
         */
        @NotBlank(message = "Email is required")
        @Email(message = "Email must be a valid address")
        String email,

        /**
         * Initial password for the new account.
         * Minimum 8 characters — enforced here and via BCrypt hashing at storage time.
         * // SECURITY: Never log or expose this field
         */
        @NotBlank(message = "Password is required")
        @Size(min = 8, message = "Password must be at least 8 characters")
        String password,

        /** Display name shown in the clinical interface (e.g., "Dr. María García"). */
        String displayName,

        /** Medical specialty (e.g., "Cirugía Bariátrica", "Nutriología"). */
        String specialty,

        /**
         * Optional clinical center to assign the doctor to immediately upon creation.
         * If null, the doctor must be assigned separately via the assign-center endpoint.
         */
        UUID initialCenterId

) {
}
