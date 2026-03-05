package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.response.NutritionLogResponse;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.time.LocalDate;
import java.util.List;

/**
 * Inbound port for retrieving a patient's nutritional adherence history.
 *
 * <p>Returns logs within a configurable date range. Used by nutritionists and
 * clinical coordinators to assess dietary compliance trends.
 *
 * // COMPLIANCE: HIPAA — Nutritional history is health data; access restricted by role at controller
 */
public interface GetNutritionLogsUseCase {

    /**
     * Retrieves nutrition logs for a patient within a date range.
     *
     * @param patientId        the patient whose logs to retrieve
     * @param clinicalCenterId the tenant scope
     * @param from             start date (inclusive)
     * @param to               end date (inclusive)
     * @return list of nutrition log responses ordered by date descending
     */
    List<NutritionLogResponse> getLogs(PatientId patientId, TenantId clinicalCenterId,
                                        LocalDate from, LocalDate to);
}
