package com.bariatric.platform.infrastructure.persistence.repo;

import com.bariatric.platform.infrastructure.persistence.entity.MealEntryEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * Spring Data JPA repository for meal entry persistence.
 */
@Repository
public interface MealEntryJpaRepository extends JpaRepository<MealEntryEntity, UUID> {

    @Query("""
            FROM MealEntryEntity e
            WHERE e.patientId = :patientId
              AND e.clinicalCenterId = :tenantId
              AND e.logDate = :logDate
            ORDER BY e.loggedAt ASC
            """)
    List<MealEntryEntity> findByPatientAndDate(
            @Param("patientId") UUID patientId,
            @Param("tenantId") UUID tenantId,
            @Param("logDate") LocalDate logDate
    );
}
