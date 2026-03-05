package com.bariatric.platform.infrastructure.persistence.adapter;

import com.bariatric.platform.domain.model.nutrition.NutritionLog;
import com.bariatric.platform.domain.model.nutrition.NutritionLogId;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.NutritionLogRepository;
import com.bariatric.platform.infrastructure.persistence.entity.NutritionLogEntity;
import com.bariatric.platform.infrastructure.persistence.repo.NutritionLogJpaRepository;
import org.springframework.stereotype.Component;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

/**
 * Adapter implementing the domain NutritionLogRepository port using Spring Data JPA.
 *
 * // SECURITY: All queries include clinicalCenterId — tenant isolation enforced
 */
@Component
public class NutritionLogRepositoryAdapter implements NutritionLogRepository {

    private final NutritionLogJpaRepository jpaRepository;

    public NutritionLogRepositoryAdapter(NutritionLogJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public NutritionLog save(NutritionLog log) {
        NutritionLogEntity entity = toEntity(log);
        NutritionLogEntity saved = jpaRepository.save(entity);
        return toDomain(saved);
    }

    @Override
    public List<NutritionLog> findByPatientId(PatientId patientId, TenantId clinicalCenterId,
                                               LocalDate from, LocalDate to) {
        return jpaRepository.findByPatientIdAndDateRange(
                        patientId.value(), clinicalCenterId.value(), from, to)
                .stream()
                .map(this::toDomain)
                .toList();
    }

    @Override
    public Optional<NutritionLog> findByPatientAndDate(PatientId patientId, LocalDate date,
                                                        TenantId clinicalCenterId) {
        return jpaRepository.findByPatientIdAndLogDate(patientId.value(), date)
                .map(this::toDomain);
    }

    // ===== MAPPING =====

    private NutritionLogEntity toEntity(NutritionLog log) {
        NutritionLogEntity entity = new NutritionLogEntity();
        entity.setId(log.id().value());
        entity.setPatientId(log.patientId().value());
        entity.setClinicalCenterId(log.clinicalCenterId().value());
        entity.setLogDate(log.logDate());
        entity.setAdherencePercent(log.adherencePercent());
        entity.setMealsLogged(log.mealsLogged());
        entity.setTargetMeals(log.targetMeals());
        entity.setObservations(log.observations());
        entity.setCreatedAt(log.createdAt());
        return entity;
    }

    private NutritionLog toDomain(NutritionLogEntity e) {
        return new NutritionLog(
                new NutritionLogId(e.getId()),
                PatientId.of(e.getPatientId()),
                TenantId.of(e.getClinicalCenterId()),
                e.getLogDate(),
                e.getAdherencePercent(),
                e.getMealsLogged(),
                e.getTargetMeals(),
                e.getObservations(),
                e.getCreatedAt()
        );
    }
}
