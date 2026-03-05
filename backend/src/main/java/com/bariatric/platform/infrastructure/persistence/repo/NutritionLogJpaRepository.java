package com.bariatric.platform.infrastructure.persistence.repo;

import com.bariatric.platform.infrastructure.persistence.entity.NutritionLogEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Spring Data JPA repository for NutritionLogEntity.
 *
 * // SECURITY: ALL methods must include clinicalCenterId — tenant isolation mandatory
 */
public interface NutritionLogJpaRepository extends JpaRepository<NutritionLogEntity, UUID> {

    Optional<NutritionLogEntity> findByPatientIdAndLogDate(UUID patientId, LocalDate logDate);

    // NOTE: :from and :to must NEVER be null — PostgreSQL cannot infer type of
    // nullable LocalDate params in JPQL IS NULL expressions (SQLState 42P18).
    // Callers must provide non-null defaults (e.g. now()-30d / now()).
    @Query("SELECT n FROM NutritionLogEntity n WHERE n.patientId = :patientId " +
           "AND n.clinicalCenterId = :clinicalCenterId " +
           "AND n.logDate >= :from " +
           "AND n.logDate <= :to " +
           "ORDER BY n.logDate DESC")
    List<NutritionLogEntity> findByPatientIdAndDateRange(
            @Param("patientId") UUID patientId,
            @Param("clinicalCenterId") UUID clinicalCenterId,
            @Param("from") LocalDate from,
            @Param("to") LocalDate to);
}
