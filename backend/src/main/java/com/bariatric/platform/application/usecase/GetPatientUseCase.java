package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.response.PatientResponse;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.util.List;

/**
 * Inbound port for retrieving patient data.
 *
 * <p>Two retrieval paths are supported:
 * <ul>
 *   <li>By synthetic {@link PatientId} — used by DOCTOR and ADMIN roles</li>
 *   <li>By the linked user account UUID — used by PATIENT role for self-service (/me)</li>
 * </ul>
 *
 * <p>All paths require a {@link TenantId} for tenant-scoped isolation.
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.312(a)(1) - Access control: every retrieval
 *               path enforces tenant scope and role-based access at the controller.
 */
public interface GetPatientUseCase {

    /**
     * Retrieves a patient by their synthetic UUID within the current clinical center.
     *
     * <p>Returns a non-PHI {@link PatientResponse}. If the patient does not exist
     * in the given tenant, an {@code EntityNotFoundException} is thrown (identical
     * response for "not found" and "different tenant" to prevent information leakage).
     *
     * @param patientId        the patient's synthetic identifier
     * @param clinicalCenterId the current user's tenant scope
     * @return non-PHI patient response DTO
     */
    PatientResponse getById(PatientId patientId, TenantId clinicalCenterId);

    /**
     * Lists all patients in the given clinical center with pagination.
     *
     * @param clinicalCenterId the tenant scope
     * @param page             1-based page number
     * @param pageSize         maximum items per page
     * @return list of patient response DTOs (no PHI)
     */
    List<PatientResponse> listByTenant(TenantId clinicalCenterId, int page, int pageSize);

    /**
     * Retrieves a patient by the user account UUID linked to their patient record.
     *
     * <p>Used by the {@code GET /api/v1/patients/me} endpoint to allow authenticated
     * PATIENT role users to view their own clinical summary without knowing their
     * internal PatientId.
     *
     * @param userId           the UUID of the authenticated user (from JWT sub claim)
     * @param clinicalCenterId the current user's tenant scope
     * @return non-PHI patient response DTO
     */
    PatientResponse getByUserId(String userId, TenantId clinicalCenterId);
}
