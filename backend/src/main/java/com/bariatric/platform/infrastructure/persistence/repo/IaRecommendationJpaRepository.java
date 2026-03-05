package com.bariatric.platform.infrastructure.persistence.repo;

import com.bariatric.platform.infrastructure.persistence.entity.IaRecommendationEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Spring Data JPA repository for AI recommendation persistence.
 *
 * <p>All query methods that accept a {@code clinicalCenterId} parameter include it
 * as a mandatory filter. This is the infrastructure-layer enforcement of tenant isolation
 * for the AI recommendation aggregate.
 *
 * <p>Note: Hibernate's {@code @TenantId} filter applies automatically for standard
 * Spring Data methods. The custom JPQL queries below explicitly include the tenant
 * filter as defense-in-depth.
 *
 * // SECURITY: Never add a query method that retrieves recommendations without
 *              a clinicalCenterId constraint. Cross-tenant AI data access is a
 *              critical HIPAA violation.
 */
public interface IaRecommendationJpaRepository extends JpaRepository<IaRecommendationEntity, UUID> {

    /**
     * Finds all unreviewed recommendations for a clinical center, ordered by creation time.
     * Used to populate the physician's AI review worklist.
     *
     * @param clinicalCenterId the tenant identifier
     * @return list of pending recommendations, oldest first
     */
    @Query("SELECT r FROM IaRecommendationEntity r " +
           "WHERE r.clinicalCenterId = :clinicalCenterId " +
           "AND r.reviewedByDoctor = false " +
           "ORDER BY r.generatedAt ASC")
    List<IaRecommendationEntity> findPendingReview(@Param("clinicalCenterId") UUID clinicalCenterId);

    /**
     * Finds a specific recommendation by ID within a clinical center tenant.
     *
     * // SECURITY: tenantId filter mandatory — prevents cross-tenant access
     *
     * @param recommendationId the recommendation UUID
     * @param clinicalCenterId the tenant identifier
     * @return the recommendation if found within the tenant
     */
    @Query("SELECT r FROM IaRecommendationEntity r " +
           "WHERE r.recommendationId = :recommendationId " +
           "AND r.clinicalCenterId = :clinicalCenterId")
    Optional<IaRecommendationEntity> findByIdAndTenant(
            @Param("recommendationId") UUID recommendationId,
            @Param("clinicalCenterId") UUID clinicalCenterId);

    /**
     * Finds all recommendations for a patient within a clinical center.
     *
     * @param patientId        the patient UUID
     * @param clinicalCenterId the tenant identifier
     * @return list of recommendations, newest first
     */
    @Query("SELECT r FROM IaRecommendationEntity r " +
           "WHERE r.patientId = :patientId " +
           "AND r.clinicalCenterId = :clinicalCenterId " +
           "ORDER BY r.generatedAt DESC")
    List<IaRecommendationEntity> findByPatientAndTenant(
            @Param("patientId") UUID patientId,
            @Param("clinicalCenterId") UUID clinicalCenterId);

    /**
     * Counts unreviewed recommendations for a clinical center.
     * Used for the dashboard KPI badge indicating pending AI reviews.
     *
     * @param clinicalCenterId the tenant identifier
     * @return count of pending review items
     */
    @Query("SELECT COUNT(r) FROM IaRecommendationEntity r " +
           "WHERE r.clinicalCenterId = :clinicalCenterId " +
           "AND r.reviewedByDoctor = false")
    long countPendingReview(@Param("clinicalCenterId") UUID clinicalCenterId);
}
