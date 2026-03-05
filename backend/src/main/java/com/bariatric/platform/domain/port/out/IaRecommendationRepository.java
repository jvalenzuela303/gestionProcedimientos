package com.bariatric.platform.domain.port.out;

import com.bariatric.platform.domain.model.recommendation.IaRecommendation;
import com.bariatric.platform.domain.model.recommendation.RecommendationId;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.util.List;
import java.util.Optional;

/**
 * Outbound repository port for persisting and retrieving AI clinical recommendations.
 *
 * <p>Implementations must enforce tenant isolation: all query methods receiving a
 * {@code TenantId} must include it as a mandatory filter. Cross-tenant data access
 * via this port is a HIPAA violation.
 *
 * <p>The repository models an append-only store: recommendations are created once
 * and may only have their review fields updated. No delete operations are exposed.
 *
 * // COMPLIANCE: HIPAA §164.312(b) - Audit controls: all recommendations are
 *                retained indefinitely as part of the clinical audit trail.
 *                No physical deletion is permitted through this port.
 */
public interface IaRecommendationRepository {

    /**
     * Persists a new AI recommendation or updates the review fields of an existing one.
     *
     * <p>If the recommendation already exists (same {@code recommendationId}), only
     * {@code reviewedByDoctor}, {@code doctorNotes}, and {@code reviewedAt} may be
     * updated — the infrastructure adapter must enforce this restriction.
     *
     * @param recommendation the recommendation to persist
     * @return the persisted recommendation (may have infrastructure-generated metadata)
     */
    IaRecommendation save(IaRecommendation recommendation);

    /**
     * Retrieves all AI recommendations that have not yet been reviewed by a physician,
     * scoped to the specified clinical center tenant.
     *
     * <p>This query drives the physician dashboard's "pending AI review" worklist.
     * Recommendations pending review for more than 24 hours should trigger an escalation
     * notification.
     *
     * @param tenantId the clinical center identifier (tenant isolation filter)
     * @return unmodifiable list of unreviewed recommendations, ordered by generatedAt ascending
     */
    List<IaRecommendation> findPendingReview(TenantId tenantId);

    /**
     * Retrieves a specific recommendation by its identifier, scoped to a tenant.
     *
     * // SECURITY: tenantId parameter is mandatory — implementations must never
     *              retrieve a recommendation without the tenant filter.
     *
     * @param recommendationId the unique identifier of the recommendation
     * @param tenantId         the clinical center (tenant) context
     * @return the recommendation, or empty if not found or belongs to a different tenant
     */
    Optional<IaRecommendation> findById(RecommendationId recommendationId, TenantId tenantId);

    /**
     * Retrieves all AI recommendations for a specific patient within a tenant.
     *
     * @param patientId the patient identifier
     * @param tenantId  the clinical center (tenant) context
     * @return unmodifiable list of recommendations for the patient, ordered by generatedAt descending
     */
    List<IaRecommendation> findByPatient(PatientId patientId, TenantId tenantId);

    /**
     * Counts unreviewed recommendations for a tenant, used for dashboard KPI badges.
     *
     * @param tenantId the clinical center identifier
     * @return count of recommendations with reviewedByDoctor=false
     */
    long countPendingReview(TenantId tenantId);
}
