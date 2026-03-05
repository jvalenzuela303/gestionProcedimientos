package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.response.MealEntryResponse;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * Inbound port — retrieves meal entries for a patient on a given date.
 */
public interface GetMealEntriesUseCase {

    List<MealEntryResponse> execute(UUID patientId, UUID tenantId, LocalDate date);
}
