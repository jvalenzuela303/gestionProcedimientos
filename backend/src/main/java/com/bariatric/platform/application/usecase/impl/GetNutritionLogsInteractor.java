package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.response.NutritionLogResponse;
import com.bariatric.platform.application.usecase.GetNutritionLogsUseCase;
import com.bariatric.platform.domain.model.nutrition.NutritionLog;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.NutritionLogRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.List;

/**
 * Interactor for retrieving nutritional adherence history for a patient.
 *
 * // SECURITY: Restricted to DOCTOR, NURSE, PATIENT (own data) at controller
 */
@Service
@Transactional(readOnly = true)
public class GetNutritionLogsInteractor implements GetNutritionLogsUseCase {

    private final NutritionLogRepository nutritionLogRepository;

    public GetNutritionLogsInteractor(NutritionLogRepository nutritionLogRepository) {
        this.nutritionLogRepository = nutritionLogRepository;
    }

    @Override
    public List<NutritionLogResponse> getLogs(PatientId patientId, TenantId clinicalCenterId,
                                               LocalDate from, LocalDate to) {
        return nutritionLogRepository.findByPatientId(patientId, clinicalCenterId, from, to)
                .stream()
                .map(this::toResponse)
                .toList();
    }

    private NutritionLogResponse toResponse(NutritionLog log) {
        int mealAdherencePct = log.targetMeals() > 0
                ? (int) Math.round(100.0 * log.mealsLogged() / log.targetMeals())
                : 0;
        return new NutritionLogResponse(
                log.id().value().toString(),
                log.patientId().value().toString(),
                log.clinicalCenterId().value().toString(),
                log.logDate(),
                log.adherencePercent(),
                log.mealsLogged(),
                log.targetMeals(),
                mealAdherencePct,
                log.observations(),
                log.createdAt()
        );
    }
}
