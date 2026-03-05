package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.request.LogNutritionRequest;
import com.bariatric.platform.application.dto.response.NutritionLogResponse;
import com.bariatric.platform.domain.model.shared.PatientId;

/**
 * Inbound port for logging a patient's daily nutritional adherence.
 *
 * <p>One log per patient per day. If a log already exists for the date,
 * the interactor updates the existing entry rather than creating a duplicate.
 *
 * // COMPLIANCE: HIPAA — Nutritional data is health information; audit logged on write
 */
public interface LogNutritionUseCase {

    /**
     * Records or updates a patient's daily nutritional adherence log.
     *
     * <p>If an entry already exists for the given patient and date, it is updated
     * in-place. Otherwise, a new entry is created.
     *
     * @param patientId the patient for whom to log nutrition
     * @param request   the nutrition log data
     * @return the saved nutrition log response
     */
    NutritionLogResponse log(PatientId patientId, LogNutritionRequest request);
}
