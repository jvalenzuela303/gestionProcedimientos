package com.bariatric.platform.infrastructure.persistence.adapter;

import com.bariatric.platform.domain.model.nutrition.MealEntry;
import com.bariatric.platform.domain.model.nutrition.MealEntryId;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.MealEntryRepository;
import com.bariatric.platform.infrastructure.persistence.entity.MealEntryEntity;
import com.bariatric.platform.infrastructure.persistence.repo.MealEntryJpaRepository;
import org.springframework.stereotype.Component;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * JPA-backed adapter implementing the {@link MealEntryRepository} outbound port.
 */
@Component
public class MealEntryPersistenceAdapter implements MealEntryRepository {

    private final MealEntryJpaRepository jpaRepo;

    public MealEntryPersistenceAdapter(MealEntryJpaRepository jpaRepo) {
        this.jpaRepo = jpaRepo;
    }

    @Override
    public List<MealEntry> findByPatientAndDate(UUID patientId, UUID tenantId, LocalDate date) {
        return jpaRepo.findByPatientAndDate(patientId, tenantId, date)
                .stream()
                .map(this::toDomain)
                .toList();
    }

    @Override
    public MealEntry save(MealEntry entry) {
        MealEntryEntity entity = toEntity(entry);
        return toDomain(jpaRepo.save(entity));
    }

    // -----------------------------------------------------------------------
    // Mapping helpers
    // -----------------------------------------------------------------------

    private MealEntry toDomain(MealEntryEntity e) {
        return new MealEntry(
                MealEntryId.of(e.getId()),
                PatientId.of(e.getPatientId()),
                TenantId.of(e.getClinicalCenterId()),
                e.getLogDate(),
                e.getMealType(),
                e.getFoodName(),
                e.getQuantity(),
                e.getNotes(),
                e.getLoggedAt()
        );
    }

    private MealEntryEntity toEntity(MealEntry m) {
        MealEntryEntity e = new MealEntryEntity();
        e.setId(m.id().value());
        e.setPatientId(m.patientId().value());
        e.setClinicalCenterId(m.clinicalCenterId().value());
        e.setLogDate(m.logDate());
        e.setMealType(m.mealType());
        e.setFoodName(m.foodName());
        e.setQuantity(m.quantity());
        e.setNotes(m.notes());
        e.setLoggedAt(m.loggedAt());
        return e;
    }
}
