package com.bariatric.platform.infrastructure.persistence.repo;

import com.bariatric.platform.infrastructure.persistence.entity.SurgeryEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Spring Data JPA repository for SurgeryEntity.
 *
 * // SECURITY: ALL queries must include clinicalCenterId — tenant isolation mandatory
 */
public interface SurgeryJpaRepository extends JpaRepository<SurgeryEntity, UUID> {

    Optional<SurgeryEntity> findByIdAndClinicalCenterId(UUID id, UUID clinicalCenterId);

    List<SurgeryEntity> findByPatientIdAndClinicalCenterId(UUID patientId, UUID clinicalCenterId);

    /**
     * Counts total capacity slots for non-cancelled surgeries on a specific date.
     * Compares scheduledAt timestamps within the UTC date range.
     */
    @Query("""
           SELECT COALESCE(SUM(s.capacitySlot), 0)
           FROM SurgeryEntity s
           WHERE s.clinicalCenterId = :clinicalCenterId
             AND s.scheduledAt >= :dayStart
             AND s.scheduledAt < :dayEnd
             AND s.status <> 'CANCELLED'
           """)
    int sumCapacitySlotsByDate(@Param("clinicalCenterId") UUID clinicalCenterId,
                                @Param("dayStart") Instant dayStart,
                                @Param("dayEnd") Instant dayEnd);

    @Query("""
           SELECT s FROM SurgeryEntity s
           WHERE s.clinicalCenterId = :clinicalCenterId
             AND s.scheduledAt >= :dayStart
             AND s.scheduledAt < :dayEnd
           """)
    List<SurgeryEntity> findByClinicalCenterIdAndScheduledAtBetween(
            @Param("clinicalCenterId") UUID clinicalCenterId,
            @Param("dayStart") Instant dayStart,
            @Param("dayEnd") Instant dayEnd);

    /**
     * Finds surgeries in SCHEDULED or IN_PROGRESS status within a UTC date range.
     * Used for the weekly/monthly calendar view.
     */
    @Query(value = """
           SELECT * FROM surgeries
           WHERE clinical_center_id = :tenantId::uuid
             AND (scheduled_at AT TIME ZONE 'UTC')::date BETWEEN :fromDate AND :toDate
             AND status IN ('SCHEDULED', 'IN_PROGRESS')
           ORDER BY scheduled_at ASC
           """, nativeQuery = true)
    List<SurgeryEntity> findByDateRangeAndCenter(
            @Param("tenantId") String tenantId,
            @Param("fromDate") LocalDate fromDate,
            @Param("toDate") LocalDate toDate);

    /**
     * Finds all surgeries (any status) on a specific UTC date for the daily calendar view.
     */
    @Query(value = """
           SELECT * FROM surgeries
           WHERE clinical_center_id = :tenantId::uuid
             AND (scheduled_at AT TIME ZONE 'UTC')::date = :date
           ORDER BY scheduled_at ASC
           """, nativeQuery = true)
    List<SurgeryEntity> findByDateAndCenter(
            @Param("tenantId") String tenantId,
            @Param("date") LocalDate date);
}
