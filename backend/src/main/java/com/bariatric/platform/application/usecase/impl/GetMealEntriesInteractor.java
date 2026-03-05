package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.response.MealEntryResponse;
import com.bariatric.platform.application.usecase.GetMealEntriesUseCase;
import com.bariatric.platform.domain.port.out.MealEntryRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * Retrieves meal entries for a patient on a given date.
 *
 * // COMPLIANCE: HIPAA — query results must not be logged in full
 */
@Service
public class GetMealEntriesInteractor implements GetMealEntriesUseCase {

    private final MealEntryRepository repository;

    public GetMealEntriesInteractor(MealEntryRepository repository) {
        this.repository = repository;
    }

    @Override
    @Transactional(readOnly = true)
    public List<MealEntryResponse> execute(UUID patientId, UUID tenantId, LocalDate date) {
        return repository.findByPatientAndDate(patientId, tenantId, date)
                .stream()
                .map(MealEntryResponse::from)
                .toList();
    }
}
