package com.bariatric.platform.domain.port.out;

import com.bariatric.platform.domain.model.patient.CandidacyStatus;
import com.bariatric.platform.domain.model.patient.Patient;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.util.List;
import java.util.Optional;

/**
 * Output port for patient persistence operations in the bariatric domain.
 *
 * <p>This interface is defined in the domain layer and implemented in the infrastructure
 * layer (by {@code PatientRepositoryAdapter}). The domain never depends on JPA or Spring
 * Data — it only depends on this port interface.
 *
 * <p>All methods are tenant-scoped: every query includes the {@code TenantId} to ensure
 * strict isolation between clinical centers.
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.308(a)(4) - Access control enforced at port level
 */
public interface PatientRepository {

    /**
     * Lightweight projection of patient data needed for the weekly dropout risk batch job.
     *
     * <p>Only de-identifiable clinical metrics are included — no tokenized PHI.
     * The batch job uses these to compute dropout risk scores across all active patients
     * without loading the full patient aggregate.
     *
     * @param patientId        the patient's synthetic identifier
     * @param clinicalCenterId the tenant scope
     * @param daysSinceLastCheckup   days elapsed since the last clinical checkup
     * @param appointmentCompliancePct attendance compliance rate [0-100]
     * @param hasSystematicAbsence    true if patient has 2+ consecutive absences
     * @param hasWeightRegain         true if post-op weight regain >10% is detected
     * @param daysSinceLastAppOpen    days since last mobile app interaction
     * @param hasEmotionalRisk        true if psychological risk flag is active
     */
    record ActivePatientSummary(
            PatientId patientId,
            TenantId clinicalCenterId,
            int daysSinceLastCheckup,
            double appointmentCompliancePct,
            boolean hasSystematicAbsence,
            boolean hasWeightRegain,
            int daysSinceLastAppOpen,
            boolean hasEmotionalRisk
    ) {}

    /**

    /**
     * Finds a patient by their synthetic ID within a specific clinical center.
     *
     * <p>Returns empty if the patient does not exist OR if it belongs to a different tenant,
     * preventing cross-tenant information leakage through existence checks.
     *
     * @param patientId        the patient's synthetic identifier
     * @param clinicalCenterId the tenant scope for this query
     * @return an Optional containing the patient if found in the given tenant
     */
    Optional<Patient> findById(PatientId patientId, TenantId clinicalCenterId);

    /**
     * Finds a patient by their linked user account UUID within a specific clinical center.
     * Used by the {@code GET /api/v1/patients/me} endpoint for PATIENT role self-service.
     *
     * @param userId           the UUID of the linked user account (from JWT sub claim)
     * @param clinicalCenterId the tenant scope
     * @return an Optional containing the patient if found in this tenant
     */
    Optional<Patient> findByUserId(java.util.UUID userId, TenantId clinicalCenterId);

    /**
     * Persists a new or updated patient aggregate.
     * The operation is an upsert — if the patient already exists, it is updated.
     *
     * @param patient the patient aggregate to persist
     * @return the persisted patient (may have updated fields like audit metadata)
     */
    Patient save(Patient patient);

    /**
     * Retrieves all patients belonging to a clinical center with pagination support.
     *
     * @param clinicalCenterId the tenant scope
     * @param offset           zero-based page offset
     * @param limit            maximum number of results to return
     * @return a list of patients in the given tenant, ordered by creation date descending
     */
    List<Patient> findAllByTenant(TenantId clinicalCenterId, int offset, int limit);

    /**
     * Finds all patients in a clinical center whose candidacy status matches
     * a specific type (Eligible, Pending, or NotEligible).
     *
     * <p>Used by clinical coordinators to manage their candidacy evaluation workqueue.
     *
     * @param statusType       the candidacy status class to filter by
     * @param clinicalCenterId the tenant scope
     * @return list of patients with the matching candidacy status type
     */
    List<Patient> findByCandidacyStatus(Class<? extends CandidacyStatus> statusType,
                                         TenantId clinicalCenterId);

    /**
     * Checks whether a patient exists within a specific clinical center.
     *
     * @param patientId        the patient's synthetic identifier
     * @param clinicalCenterId the tenant scope
     * @return true if the patient exists in this tenant
     */
    boolean existsById(PatientId patientId, TenantId clinicalCenterId);

    /**
     * Links an existing patient record to a user account (one-time operation).
     *
     * <p>Used during PATIENT self-registration to associate the patient aggregate
     * with the authenticated user's JWT identity. The operation is conditional:
     * if {@code user_id} is already set for this patient, the row is not modified
     * (no-op). This prevents accidental account hijacking.
     *
     * <p>After this call, {@code GET /api/v1/patients/me} (which queries by userId)
     * will resolve to this patient record.
     *
     * @param patientId the patient's synthetic identifier (UUID)
     * @param userId    the UUID of the user account from the JWT {@code sub} claim
     * @param tenantId  tenant scope — enforced in the UPDATE WHERE clause
     *
     * // SECURITY: Only links when user_id IS NULL — prevents overwriting existing links
     */
    void linkUserAccount(java.util.UUID patientId, java.util.UUID userId, TenantId tenantId);

    /**
     * Retrieves lightweight summaries of all active patients across all clinical centers,
     * used by the weekly dropout risk batch job ({@code DropoutRiskScheduler}).
     *
     * <p>"Active" is defined as: patient registered, has at least one completed surgery
     * or is in post-operative follow-up, and is not marked inactive/discharged.
     *
     * <p>The returned {@link ActivePatientSummary} records contain only clinical metrics
     * necessary for risk scoring — no tokenized PHI fields are included.
     *
     * // COMPLIANCE: HIPAA §164.312(e)(2)(ii) - Minimum necessary principle:
     *               Only the minimum required data for risk scoring is returned.
     *
     * @return list of active patient summaries across all tenants (system-level operation)
     */
    List<ActivePatientSummary> findAllActiveForDropoutRisk();
}
