package com.bariatric.platform.application.mapper;

import com.bariatric.platform.application.dto.response.CandidacyEvaluationResponse;
import com.bariatric.platform.application.dto.response.PatientResponse;
import com.bariatric.platform.domain.model.patient.CandidacyStatus;
import com.bariatric.platform.domain.model.patient.Comorbidity;
import com.bariatric.platform.domain.model.patient.Patient;

import java.math.BigDecimal;
import java.util.List;

/**
 * Mapper between domain Patient aggregate and application-layer DTOs.
 *
 * <p>This mapper is in the application layer. It never returns PHI — it maps only
 * clinical metrics and synthetic identifiers. Detokenization for display purposes
 * is handled by a separate authorized flow.
 *
 * // SECURITY: This mapper MUST NOT include PersonalInfoTokens fields in any DTO
 * // COMPLIANCE: HIPAA - Only non-PHI fields flow to API response layer
 */
public class PatientMapper {

    /**
     * Maps a Patient domain aggregate to a non-PHI PatientResponse DTO.
     *
     * @param patient the domain patient aggregate
     * @return a PatientResponse safe for API serialization
     */
    public PatientResponse toResponse(Patient patient) {
        return toResponse(patient, null);
    }

    /**
     * Maps a Patient domain aggregate to a PatientResponse DTO, including the
     * linked app user UUID. This overload is used by endpoints that know the
     * userId at the application level (e.g. GET /patients/me).
     *
     * @param patient the domain patient aggregate
     * @param userId  UUID string of the linked app user account, or null if unknown
     * @return a PatientResponse safe for API serialization
     */
    public PatientResponse toResponse(Patient patient, String userId) {
        String statusType = determineCandidacyStatusType(patient.candidacyStatus());

        List<String> comorbidityIcd10Codes = patient.comorbidities().stream()
                .map(Comorbidity::getIcd10Code)
                .toList();

        return new PatientResponse(
                patient.id().toString(),
                patient.clinicalCenterId().toString(),
                patient.anthropometric().bmi(),
                patient.anthropometric().weightKg(),
                patient.anthropometric().heightCm(),
                comorbidityIcd10Codes,
                patient.lifecycleStage(),
                statusType,
                true,
                patient.audit().createdAt(),
                patient.audit().updatedAt(),
                patient.assignedDoctorId() != null ? patient.assignedDoctorId().toString() : null,
                userId,
                patient.previousTreatments()
        );
    }

    /**
     * Maps a Patient aggregate and its evaluated candidacy status to a
     * CandidacyEvaluationResponse DTO.
     *
     * @param patient the patient whose candidacy was just evaluated
     * @return the candidacy evaluation response DTO
     */
    public CandidacyEvaluationResponse toCandidacyResponse(Patient patient) {
        BigDecimal bmi = patient.anthropometric().bmi();
        String bmiCategory = determineBmiCategory(bmi);
        boolean hasQualifyingComorbidity = patient.hasQualifyingComorbidity();
        String patientId = patient.id().toString();

        return switch (patient.candidacyStatus()) {
            case CandidacyStatus.Eligible e ->
                new CandidacyEvaluationResponse(
                        patientId, "ELIGIBLE", e.reason(), List.of(),
                        bmi, bmiCategory, hasQualifyingComorbidity,
                        java.time.Instant.now(),
                        false, null, null, null, false, null
                );
            case CandidacyStatus.Pending p ->
                new CandidacyEvaluationResponse(
                        patientId, "PENDING", null, p.pendingItems(),
                        bmi, bmiCategory, hasQualifyingComorbidity,
                        java.time.Instant.now(),
                        false, null, null, null, false, null
                );
            case CandidacyStatus.NotEligible ne ->
                new CandidacyEvaluationResponse(
                        patientId, "NOT_ELIGIBLE", ne.reason(), List.of(),
                        bmi, bmiCategory, hasQualifyingComorbidity,
                        java.time.Instant.now(),
                        false, null, null, null, false, null
                );
            case null ->
                throw new IllegalStateException("Patient candidacy status is null after evaluation");
        };
    }

    /**
     * Determines a string representation of the candidacy status type
     * for API responses.
     *
     * @param status the candidacy status (may be null if not yet evaluated)
     * @return "ELIGIBLE", "PENDING", "NOT_ELIGIBLE", or "NOT_EVALUATED"
     */
    private String determineCandidacyStatusType(CandidacyStatus status) {
        if (status == null) return "NOT_EVALUATED";
        return switch (status) {
            case CandidacyStatus.Eligible ignored -> "ELIGIBLE";
            case CandidacyStatus.Pending ignored -> "PENDING";
            case CandidacyStatus.NotEligible ignored -> "NOT_ELIGIBLE";
        };
    }

    /**
     * Returns a clinical BMI category string based on the calculated BMI value.
     *
     * @param bmi the calculated BMI
     * @return a descriptive BMI category string
     */
    private String determineBmiCategory(BigDecimal bmi) {
        if (bmi.compareTo(new BigDecimal("30")) < 0) return "BELOW_THRESHOLD";
        if (bmi.compareTo(new BigDecimal("35")) < 0) return "EXCEPTIONAL_RANGE_30_35";
        if (bmi.compareTo(new BigDecimal("40")) < 0) return "BORDERLINE_RANGE_35_40";
        return "ABSOLUTE_INDICATION_GTE_40";
    }
}
