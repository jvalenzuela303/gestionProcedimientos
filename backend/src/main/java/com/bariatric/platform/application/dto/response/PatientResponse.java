package com.bariatric.platform.application.dto.response;

import com.bariatric.platform.domain.model.patient.PatientLifecycleStage;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;

/**
 * Response DTO for patient data — contains ZERO PII.
 *
 * <p>This DTO is returned by patient-related API endpoints. It deliberately excludes
 * all PII fields (name, DOB, phone, email, national ID). Only synthetic identifiers,
 * clinical metrics, and non-identifying clinical data are included.
 *
 * <p>If the UI needs to display patient name, it must request detokenization through
 * a separate, explicitly authorized endpoint with additional audit logging.
 *
 * // SECURITY: This DTO is safe to log and cache — contains no PHI
 * // COMPLIANCE: HIPAA 45 CFR §164.514(b) - Minimum necessary de-identification
 */
public record PatientResponse(

        /** The patient's synthetic UUID identifier. Safe to expose. */
        String id,

        /** The clinical center UUID this patient belongs to. */
        String clinicalCenterId,

        /**
         * Calculated BMI — a clinical value, not PII.
         * Displayed to 2 decimal places.
         */
        BigDecimal bmi,

        /** Weight in kilograms — clinical metric, not PII per HIPAA Safe Harbor. */
        BigDecimal weightKg,

        /** Height in centimeters — clinical metric. */
        BigDecimal heightCm,

        /**
         * List of ICD-10 codes for the patient's comorbidities.
         * Clinical codes, not identifying information.
         */
        List<String> comorbidityIcd10Codes,

        /** Current position in the bariatric care pathway. */
        PatientLifecycleStage lifecycleStage,

        /**
         * High-level candidacy status type: ELIGIBLE, PENDING, or NOT_ELIGIBLE.
         * The detailed reasons are available in the candidacy evaluation endpoint.
         */
        String candidacyStatusType,

        /** Whether the patient has completed digital consent. */
        boolean consentCompleted,

        /** Timestamp when this patient record was created. */
        Instant createdAt,

        /** Timestamp of the most recent update to this patient record. */
        Instant updatedAt,

        /** UUID of the doctor assigned to this patient. Null if not yet assigned. */
        String assignedDoctorId,

        /**
         * UUID of the app user account linked to this patient record.
         * Used by the Flutter app to recognise the patient on login without
         * re-running the registration flow.
         * Null for patients registered by a doctor before the patient has
         * activated their own app account.
         *
         * // SECURITY: Synthetic UUID — not PII; safe to include in response
         */
        String userId,

        /**
         * List of previous weight-loss treatments attempted by the patient.
         * Non-PHI clinical history — safe to include in response.
         * Empty list if no prior treatments registered.
         */
        List<String> previousTreatments

) {
}
