package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.request.LogNutritionRequest;
import com.bariatric.platform.application.dto.response.NutritionLogResponse;
import com.bariatric.platform.application.usecase.LogNutritionUseCase;
import com.bariatric.platform.domain.model.nutrition.NutritionLog;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.NutritionLogRepository;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Interactor for logging or updating a patient's daily nutritional adherence.
 *
 * <p>Upsert semantics: if an entry already exists for patient+date, it is replaced.
 *
 * // COMPLIANCE: HIPAA — observations may be clinical data; never log this field
 */
@Service
@Transactional
public class LogNutritionInteractor implements LogNutritionUseCase {

    private static final int DEFAULT_TARGET_MEALS = 6; // bariatric post-op protocol

    private final NutritionLogRepository nutritionLogRepository;

    public LogNutritionInteractor(NutritionLogRepository nutritionLogRepository) {
        this.nutritionLogRepository = nutritionLogRepository;
    }

    @Override
    public NutritionLogResponse log(PatientId patientId, LogNutritionRequest request) {
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();

        // Upsert: check if entry exists for this date
        NutritionLog log = nutritionLogRepository
                .findByPatientAndDate(patientId, request.logDate(), tenantId)
                .map(existing -> new NutritionLog(
                        existing.id(),
                        existing.patientId(),
                        existing.clinicalCenterId(),
                        request.logDate(),
                        request.adherencePercent(),
                        request.mealsLogged(),
                        existing.targetMeals(),
                        request.observations(),
                        existing.createdAt()
                ))
                .orElseGet(() -> NutritionLog.create(
                        patientId,
                        tenantId,
                        request.logDate(),
                        request.adherencePercent(),
                        request.mealsLogged(),
                        DEFAULT_TARGET_MEALS,
                        request.observations()
                ));

        NutritionLog saved = nutritionLogRepository.save(log);
        return toResponse(saved);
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
