package com.bariatric.platform.application.dto.request;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;

/**
 * Request DTO for patient registration.
 *
 * <p>This DTO carries raw PII fields from the REST layer. The fields are validated
 * here using Jakarta Validation, and then tokenized in the use case interactor
 * BEFORE any persistence operation occurs.
 *
 * <p>SECURITY NOTE: These fields contain real PII. They must never be:
 * <ul>
 *   <li>Written to application logs</li>
 *   <li>Stored in database columns (they are tokenized first)</li>
 *   <li>Included in error response bodies</li>
 *   <li>Cached in Redis</li>
 * </ul>
 *
 * // SECURITY: All PII fields in this DTO are ephemeral — tokenized before persistence
 * // COMPLIANCE: GDPR Art. 25 - Privacy by design: minimum necessary data collected
 */
public record RegisterPatientRequest(

        // ===== PII FIELDS — tokenized before persistence =====

        /**
         * Patient's full legal name.
         * // SECURITY: PHI — tokenize immediately in interactor
         */
        @NotBlank(message = "Patient name is required")
        @Size(min = 2, max = 200, message = "Name must be between 2 and 200 characters")
        String fullName,

        /**
         * Patient's date of birth in ISO-8601 format (YYYY-MM-DD).
         * // SECURITY: PHI — tokenize immediately in interactor
         */
        @NotBlank(message = "Date of birth is required")
        @Pattern(regexp = "^\\d{4}-\\d{2}-\\d{2}$", message = "Date of birth must be in YYYY-MM-DD format")
        String dateOfBirth,

        /**
         * Patient's primary contact phone number (international format recommended).
         * // SECURITY: PHI — tokenize immediately in interactor
         */
        @NotBlank(message = "Phone number is required")
        @Size(max = 20, message = "Phone number must not exceed 20 characters")
        String phoneNumber,

        /**
         * Patient's email address.
         * // SECURITY: PHI — tokenize immediately in interactor
         */
        @NotBlank(message = "Email is required")
        @Size(max = 254, message = "Email must not exceed 254 characters")
        String email,

        /**
         * Patient's national identifier (e.g., CURP, DNI, SSN).
         * // SECURITY: PHI — tokenize immediately in interactor
         */
        @NotBlank(message = "National ID is required")
        @Size(max = 50, message = "National ID must not exceed 50 characters")
        String nationalId,

        /**
         * Patient's residential address.
         * // SECURITY: PHI — tokenize immediately in interactor
         */
        @Size(max = 500, message = "Address must not exceed 500 characters")
        String address,

        // ===== ANTHROPOMETRIC DATA =====

        /**
         * Patient's weight in kilograms.
         */
        @NotNull(message = "Weight in kg is required")
        @DecimalMin(value = "20.0", message = "Weight must be at least 20 kg")
        @DecimalMax(value = "700.0", message = "Weight must not exceed 700 kg")
        BigDecimal weightKg,

        /**
         * Patient's height in centimeters.
         */
        @NotNull(message = "Height in cm is required")
        @DecimalMin(value = "100.0", message = "Height must be at least 100 cm")
        @DecimalMax(value = "250.0", message = "Height must not exceed 250 cm")
        BigDecimal heightCm,

        // ===== COMORBIDITIES =====

        /**
         * List of ICD-10 codes for diagnosed comorbidities.
         * Each code will be matched against the {@link com.bariatric.platform.domain.model.patient.Comorbidity}
         * enum. Unrecognized codes are silently ignored (logged at DEBUG).
         */
        List<String> comorbidityIcd10Codes,

        // ===== MEDICAL HISTORY =====

        /**
         * Known drug, food, or environmental allergies.
         * Free-text strings; not validated against a controlled vocabulary.
         * Optional — null or empty list means no known allergies.
         */
        @Size(max = 50, message = "Cannot register more than 50 allergies")
        List<@Size(max = 200) String> allergies,

        /**
         * Previous surgical procedures or interventions.
         * Free-text strings; may include procedure name, approximate date, or institution.
         * Optional — null or empty list means no prior surgeries.
         */
        @Size(max = 50, message = "Cannot register more than 50 previous surgeries")
        List<@Size(max = 300) String> previousSurgeries,

        /**
         * Previous weight-loss treatments attempted by the patient (non-PHI clinical labels).
         * Examples: "Dieta hipocalórica", "Orlistat 1 año", "Balón gástrico".
         * Used for IFSO 2022 evaluation — documented conservative treatment failure
         * supports surgical candidacy, particularly in the BMI 35-40 range.
         * Optional — null or empty list means no prior treatments recorded.
         */
        @Size(max = 30, message = "Cannot register more than 30 previous treatments")
        List<@Size(max = 200) String> previousTreatments,

        // ===== CONSENT =====

        /**
         * Hashed representation of the patient's e-signature.
         * The hash is computed client-side before transmission.
         * // SECURITY: Raw signature must never reach the server
         */
        @NotBlank(message = "E-signature hash is required for digital consent")
        String eSignatureHash,

        /**
         * Version of the consent document presented to the patient.
         */
        @NotBlank(message = "Consent document version is required")
        String consentDocumentVersion,

        /**
         * Whether the patient consented to data use for AI model training.
         * Optional; defaults to false (opt-in model).
         * // COMPLIANCE: GDPR Art. 22 - Explicit consent for automated processing
         */
        boolean aiTrainingConsentGiven,

        /**
         * Whether the patient consented to anonymized data use for research.
         * Optional; defaults to false (opt-in model).
         */
        boolean researchConsentGiven,

        /**
         * UUID of the doctor assigned to this patient. Optional — may be assigned later.
         */
        UUID assignedDoctorId

) {
}
