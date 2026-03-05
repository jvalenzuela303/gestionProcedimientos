package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.response.MealEntryResponse;

import java.time.LocalDate;
import java.util.UUID;

/**
 * Inbound port — patient logs an individual food/meal entry.
 */
public interface AddMealEntryUseCase {

    MealEntryResponse execute(UUID patientId,
                               UUID tenantId,
                               LocalDate logDate,
                               String mealType,
                               String foodName,
                               String quantity,
                               String notes);
}
