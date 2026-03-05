package com.bariatric.platform.infrastructure.persistence.repo;

import com.bariatric.platform.infrastructure.persistence.entity.AppointmentEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Spring Data JPA repository for AppointmentEntity.
 *
 * // SECURITY: ALL methods must include clinicalCenterId — never query without tenant scope
 */
public interface AppointmentJpaRepository extends JpaRepository<AppointmentEntity, UUID> {

    Optional<AppointmentEntity> findByIdAndClinicalCenterId(UUID id, UUID clinicalCenterId);

    List<AppointmentEntity> findByPatientIdAndClinicalCenterIdOrderByStartTimeDesc(
            UUID patientId, UUID clinicalCenterId);

    // NOTE: :from and :to must NEVER be null — PostgreSQL cannot infer type of
    // nullable Instant params in JPQL IS NULL expressions (SQLState 42P18).
    // Callers must provide non-null defaults (e.g. Instant.EPOCH / far future).
    @Query("SELECT a FROM AppointmentEntity a WHERE a.patientId = :patientId " +
           "AND a.clinicalCenterId = :clinicalCenterId " +
           "AND a.startTime >= :from " +
           "AND a.startTime < :to " +
           "ORDER BY a.startTime DESC")
    List<AppointmentEntity> findByPatientIdAndTimeRange(
            @Param("patientId") UUID patientId,
            @Param("clinicalCenterId") UUID clinicalCenterId,
            @Param("from") Instant from,
            @Param("to") Instant to);

    @Query("SELECT a FROM AppointmentEntity a WHERE a.doctorId = :doctorId " +
           "AND a.clinicalCenterId = :clinicalCenterId " +
           "AND a.startTime >= :from AND a.startTime < :to " +
           "ORDER BY a.startTime ASC")
    List<AppointmentEntity> findByDoctorIdAndTimeRange(
            @Param("doctorId") UUID doctorId,
            @Param("clinicalCenterId") UUID clinicalCenterId,
            @Param("from") Instant from,
            @Param("to") Instant to);

    @Query("SELECT COUNT(a) > 0 FROM AppointmentEntity a WHERE a.doctorId = :doctorId " +
           "AND a.clinicalCenterId = :clinicalCenterId " +
           "AND a.status = 'SCHEDULED' " +
           "AND a.startTime < :endTime AND a.endTime > :startTime")
    boolean hasConflict(
            @Param("doctorId") UUID doctorId,
            @Param("clinicalCenterId") UUID clinicalCenterId,
            @Param("startTime") Instant startTime,
            @Param("endTime") Instant endTime);
}
