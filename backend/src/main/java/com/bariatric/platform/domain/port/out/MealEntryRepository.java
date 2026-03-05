package com.bariatric.platform.domain.port.out;

import com.bariatric.platform.domain.model.nutrition.MealEntry;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * Outbound port — persistence operations for {@link MealEntry}.
 */
public interface MealEntryRepository {

    /**
     * Returns all meal entries for a patient on a given date, sorted by loggedAt ascending.
     */
    List<MealEntry> findByPatientAndDate(UUID patientId, UUID tenantId, LocalDate date);

    /**
     * Persists a new meal entry.
     */
    MealEntry save(MealEntry entry);
}
