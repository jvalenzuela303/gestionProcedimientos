package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.response.MealEntryResponse;
import com.bariatric.platform.application.usecase.AddMealEntryUseCase;
import com.bariatric.platform.domain.model.nutrition.MealEntry;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.MealEntryRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.UUID;

/**
 * Patient logs an individual food/meal entry.
 *
 * // COMPLIANCE: HIPAA — only UUIDs logged; food data classified as clinical PHI
 */
@Service
public class AddMealEntryInteractor implements AddMealEntryUseCase {

    private static final Logger log = LoggerFactory.getLogger(AddMealEntryInteractor.class);

    private final MealEntryRepository repository;

    public AddMealEntryInteractor(MealEntryRepository repository) {
        this.repository = repository;
    }

    @Override
    @Transactional
    public MealEntryResponse execute(UUID patientId,
                                      UUID tenantId,
                                      LocalDate logDate,
                                      String mealType,
                                      String foodName,
                                      String quantity,
                                      String notes) {

        MealEntry entry = MealEntry.create(
                PatientId.of(patientId),
                TenantId.of(tenantId),
                logDate,
                mealType,
                foodName,
                quantity,
                notes
        );

        MealEntry saved = repository.save(entry);

        log.info("Patient {} logged meal entry {} ({}) for {}", patientId, saved.id(), mealType, logDate);

        return MealEntryResponse.from(saved);
    }
}
