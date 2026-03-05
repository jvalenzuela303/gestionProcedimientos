package com.bariatric.platform.application.dto.request;

import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.util.List;

/**
 * Simplified patient self-registration request DTO.
 *
 * <p>Used exclusively by {@code POST /api/v1/patients/self-register}, which is
 * accessible only to the PATIENT role. Unlike the doctor-side
 * {@link RegisterPatientRequest}, this DTO:
 * <ul>
 *   <li>Accepts snake_case JSON keys from the Flutter mobile client via
 *       {@code @JsonProperty}</li>
 *   <li>Does NOT require email, nationalId, or e-signature hash (not collected
 *       in the simplified mobile self-registration form)</li>
 *   <li>Sets consentDocumentVersion automatically to "self-consent-1.0"</li>
 * </ul>
 *
 * // SECURITY: PII fields tokenized before persistence in SelfRegisterPatientInteractor
 * // COMPLIANCE: GDPR Art. 25 - Data minimization: only fields necessary for the
 *               initial candidacy evaluation are collected from the mobile client.
 */
public record SelfRegisterPatientRequest(

        // ===== PII — tokenized before persistence =====

        @NotBlank(message = "Name is required")
        @Size(min = 2, max = 200)
        String name,

        // Optional — not all patients provide phone during self-registration
        String phone,

        // Optional — date of birth; YYYY-MM-DD or null
        @JsonProperty("date_of_birth")
        @Pattern(regexp = "^(\\d{4}-\\d{2}-\\d{2})?$",
                 message = "date_of_birth must be in YYYY-MM-DD format if provided")
        String dateOfBirth,

        // ===== ANTHROPOMETRIC DATA =====

        @NotNull(message = "Weight in kg is required")
        @DecimalMin(value = "20.0", message = "Weight must be at least 20 kg")
        @DecimalMax(value = "700.0", message = "Weight must not exceed 700 kg")
        @JsonProperty("weight_kg")
        BigDecimal weightKg,

        @NotNull(message = "Height in cm is required")
        @DecimalMin(value = "100.0", message = "Height must be at least 100 cm")
        @DecimalMax(value = "250.0", message = "Height must not exceed 250 cm")
        @JsonProperty("height_cm")
        BigDecimal heightCm,

        // ===== MEDICAL DATA — all optional =====

        // ICD-10 codes for comorbidities; unrecognized codes silently ignored
        List<String> comorbidities,

        // Free-text allergy descriptions
        List<String> allergies,

        @JsonProperty("previous_surgeries")
        List<String> previousSurgeries,

        @JsonProperty("previous_treatments")
        List<String> previousTreatments,

        // ===== CONSENT =====

        @JsonProperty("consent_accepted")
        boolean consentAccepted,

        @JsonProperty("privacy_accepted")
        boolean privacyAccepted,

        // ===== OPTIONAL ASSIGNMENT =====

        @JsonProperty("assigned_doctor_id")
        String assignedDoctorId

) {
}
