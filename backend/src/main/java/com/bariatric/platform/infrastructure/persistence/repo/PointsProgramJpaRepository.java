package com.bariatric.platform.infrastructure.persistence.repo;

import com.bariatric.platform.infrastructure.persistence.entity.PointsProgramEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

// NOTE: Spring Data does not allow Optional<T> as the return type when a Pageable
// parameter is present (it requires Page/Slice/List in that case). For single-row
// "latest record" queries use LIMIT inside the JPQL/SQL and drop the Pageable.

/**
 * Spring Data JPA repository for gamification points program persistence.
 *
 * <p>The points table is append-only. All queries are read-only except for
 * the standard {@code save()} operation used to append new point events.
 * No delete operations should be invoked on this repository.
 *
 * // SECURITY: All queries include clinicalCenterId as a mandatory tenant filter.
 */
public interface PointsProgramJpaRepository extends JpaRepository<PointsProgramEntity, UUID> {

    /**
     * Retrieves the most recent points event for a patient, which contains
     * the current cumulative total ({@code totalPointsAfter}).
     *
     * <p>Uses JPQL {@code LIMIT 1} to retrieve a single row so that the return
     * type can be {@code Optional<T>}. A {@code Pageable} parameter is intentionally
     * absent because Spring Data requires {@code Page/Slice/List} return types
     * whenever {@code Pageable} is present — incompatible with {@code Optional}.
     *
     * @param patientId        the patient UUID
     * @param clinicalCenterId the tenant identifier — SECURITY: mandatory tenant filter
     * @return the latest event wrapped in Optional, empty if no events exist
     */
    @Query("SELECT p FROM PointsProgramEntity p " +
           "WHERE p.patientId = :patientId " +
           "AND p.clinicalCenterId = :clinicalCenterId " +
           "ORDER BY p.awardedAt DESC " +
           "LIMIT 1")
    Optional<PointsProgramEntity> findLatestByPatientAndTenant(
            @Param("patientId") UUID patientId,
            @Param("clinicalCenterId") UUID clinicalCenterId);

    /**
     * Retrieves the recent engagement history for a patient (last N events).
     * Used to display the event feed on the gamification dashboard.
     *
     * @param patientId        the patient UUID
     * @param clinicalCenterId the tenant identifier
     * @return recent events ordered newest first
     */
    @Query("SELECT p FROM PointsProgramEntity p " +
           "WHERE p.patientId = :patientId " +
           "AND p.clinicalCenterId = :clinicalCenterId " +
           "ORDER BY p.awardedAt DESC")
    List<PointsProgramEntity> findRecentByPatientAndTenant(
            @Param("patientId") UUID patientId,
            @Param("clinicalCenterId") UUID clinicalCenterId,
            org.springframework.data.domain.Pageable pageable);

    /**
     * Computes the cumulative points total for a patient from the event history.
     * This is the authoritative aggregate — used for audit reconciliation
     * against the cached {@code totalPointsAfter} value.
     *
     * @param patientId        the patient UUID
     * @param clinicalCenterId the tenant identifier
     * @return sum of all awarded points, or 0 if no events
     */
    @Query("SELECT COALESCE(SUM(p.pointsAwarded), 0) FROM PointsProgramEntity p " +
           "WHERE p.patientId = :patientId " +
           "AND p.clinicalCenterId = :clinicalCenterId")
    int sumPointsByPatientAndTenant(
            @Param("patientId") UUID patientId,
            @Param("clinicalCenterId") UUID clinicalCenterId);

    /**
     * Counts the number of consecutive days with at least one check-in event
     * up to a given date. Used for streak calculation.
     *
     * @param patientId        the patient UUID
     * @param clinicalCenterId the tenant identifier
     * @param since            count events from this point in time
     * @return count of check-in events in the period
     */
    @Query("SELECT COUNT(p) FROM PointsProgramEntity p " +
           "WHERE p.patientId = :patientId " +
           "AND p.clinicalCenterId = :clinicalCenterId " +
           "AND p.eventType = 'CHECK_IN' " +
           "AND p.awardedAt >= :since")
    long countCheckInsSince(
            @Param("patientId") UUID patientId,
            @Param("clinicalCenterId") UUID clinicalCenterId,
            @Param("since") Instant since);
}
