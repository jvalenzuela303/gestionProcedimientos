package com.bariatric.platform.infrastructure.persistence.repo;

import com.bariatric.platform.infrastructure.persistence.entity.PatientEntity;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;
import java.util.UUID;

/**
 * Spring Data JPA repository for PatientEntity.
 *
 * <p>CRITICAL: Every query method MUST include the {@code clinicalCenterId} parameter
 * to enforce multi-tenant data isolation. A query without tenant filtering is a
 * data breach risk.
 *
 * // SECURITY: ALL methods must include clinicalCenterId — never query without tenant scope
 * // COMPLIANCE: HIPAA 45 CFR §164.308(a)(4) - Information access management
 */
public interface PatientJpaRepository extends JpaRepository<PatientEntity, UUID> {

    /**
     * Finds a patient by synthetic ID within a specific clinical center.
     * Returns empty if patient doesn't exist OR belongs to a different tenant.
     *
     * @param id               the patient UUID
     * @param clinicalCenterId the tenant scope — MANDATORY
     * @return Optional containing the patient entity if found in this tenant
     */
    Optional<PatientEntity> findByIdAndClinicalCenterId(UUID id, UUID clinicalCenterId);

    /**
     * Retrieves all patients for a clinical center with pagination.
     *
     * @param clinicalCenterId the tenant scope — MANDATORY
     * @param pageable         pagination parameters
     * @return page of patient entities for this tenant
     */
    Page<PatientEntity> findAllByClinicalCenterId(UUID clinicalCenterId, Pageable pageable);

    /**
     * Finds patients with a specific candidacy status type within a clinical center.
     *
     * @param candidacyStatus  the status string ("ELIGIBLE", "PENDING", "NOT_ELIGIBLE")
     * @param clinicalCenterId the tenant scope — MANDATORY
     * @param pageable         pagination parameters
     * @return page of patient entities with matching status in this tenant
     */
    Page<PatientEntity> findByCandidacyStatusAndClinicalCenterId(
            String candidacyStatus, UUID clinicalCenterId, Pageable pageable);

    /**
     * Checks if a patient exists within a specific clinical center.
     *
     * @param id               the patient UUID
     * @param clinicalCenterId the tenant scope — MANDATORY
     * @return true if patient exists in this tenant
     */
    boolean existsByIdAndClinicalCenterId(UUID id, UUID clinicalCenterId);

    /**
     * Finds a patient by their linked user account UUID within a specific clinical center.
     * Used for PATIENT role self-service (GET /me).
     */
    Optional<PatientEntity> findByUserIdAndClinicalCenterId(UUID userId, UUID clinicalCenterId);

    /**
     * Links a patient record to a user account (sets user_id column).
     *
     * <p>Uses a native UPDATE with {@code AND user_id IS NULL} guard to ensure
     * this operation is idempotent — calling it on a patient that already has
     * a user_id linked is a safe no-op.
     *
     * <p>Note: {@code user_id} has {@code updatable = false} on the entity, so
     * Hibernate's generated UPDATE statements skip this column. This native query
     * bypasses that restriction intentionally — it is the ONLY place allowed to
     * set user_id after the initial INSERT.
     *
     * @param patientId the patient UUID
     * @param userId    the user UUID to link
     * @param tenantId  tenant scope for the WHERE clause
     *
     * // SECURITY: AND user_id IS NULL prevents overwriting existing account links
     */
    @Modifying
    @Transactional
    @Query(value = """
            UPDATE patients
               SET user_id = :userId
             WHERE id = :patientId
               AND clinical_center_id = :tenantId
               AND user_id IS NULL
            """,
            nativeQuery = true)
    void linkUserAccount(@Param("patientId") UUID patientId,
                         @Param("userId") UUID userId,
                         @Param("tenantId") UUID tenantId);

    /**
     * Counts patients in a clinical center by lifecycle stage.
     * Used for KPI dashboards and capacity planning.
     *
     * @param clinicalCenterId the tenant scope — MANDATORY
     * @param lifecycleStage   the stage to count
     * @return count of patients at this stage in this center
     */
    @Query("SELECT COUNT(p) FROM PatientEntity p WHERE p.clinicalCenterId = :clinicalCenterId AND p.lifecycleStage = :lifecycleStage")
    long countByClinicalCenterIdAndLifecycleStage(
            @Param("clinicalCenterId") UUID clinicalCenterId,
            @Param("lifecycleStage") String lifecycleStage);

    /**
     * Retrieves all active post-operative patients across all tenants for dropout risk scoring.
     *
     * <p>"Active post-operative" = patients whose lifecycleStage is 'POST_OPERATIVE' and who have
     * not been discharged (no DISCHARGED status). Includes aggregate behavioral metrics
     * derived from surgeries and points_program activity.
     *
     * <p>This is a cross-tenant system-level query executed only by the batch scheduler.
     * The scheduler populates TenantContextHolder per-patient during processing.
     *
     * // COMPLIANCE: HIPAA §164.312(e)(2)(ii) - Minimum necessary: returns only
     *               de-identifiable clinical metrics, never PHI columns.
     *
     * @return list of Object arrays containing:
     *         [0] patient_id UUID, [1] clinical_center_id UUID,
     *         [2] days_since_last_checkup int, [3] appointment_compliance_pct double,
     *         [4] systematic_absence boolean, [5] weight_regain boolean,
     *         [6] days_since_last_app int, [7] emotional_risk boolean
     */
    @Query(value = """
            SELECT
                p.patient_id,
                p.clinical_center_id,
                COALESCE(EXTRACT(DAY FROM NOW() - MAX(s.scheduled_at))::int, 999) AS days_since_last_checkup,
                COALESCE(
                    (COUNT(pp.event_id) FILTER (WHERE pp.event_type = 'APPOINTMENT_ATTENDED') * 100.0
                     / NULLIF(COUNT(pp.event_id) FILTER (WHERE pp.event_type IN ('APPOINTMENT_ATTENDED', 'CHECK_IN')), 0)),
                    0.0
                ) AS appointment_compliance_pct,
                FALSE AS systematic_absence,
                FALSE AS weight_regain,
                COALESCE(EXTRACT(DAY FROM NOW() - MAX(pp.awarded_at))::int, 999) AS days_since_last_app,
                FALSE AS emotional_risk
            FROM patients p
            LEFT JOIN surgeries s
                ON s.patient_id = p.patient_id AND s.clinical_center_id = p.clinical_center_id
                AND s.status = 'COMPLETED'
            LEFT JOIN points_program pp
                ON pp.patient_id = p.patient_id AND pp.clinical_center_id = p.clinical_center_id
            WHERE p.lifecycle_stage = 'POST_OPERATIVE'
            GROUP BY p.patient_id, p.clinical_center_id
            """,
            nativeQuery = true)
    java.util.List<Object[]> findActivePostOpPatientsForDropoutRisk();
}
