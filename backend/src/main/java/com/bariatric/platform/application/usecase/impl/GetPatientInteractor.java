package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.response.PatientResponse;
import com.bariatric.platform.application.mapper.PatientMapper;
import com.bariatric.platform.application.usecase.GetPatientUseCase;
import com.bariatric.platform.domain.exception.EntityNotFoundException;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.PatientRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

/**
 * Use case interactor for retrieving patient data.
 *
 * <p>Supports two lookup paths:
 * <ol>
 *   <li>By synthetic {@link PatientId} — used by DOCTOR/ADMIN viewing a specific patient</li>
 *   <li>By user account UUID — used by PATIENT role for self-service (GET /me)</li>
 * </ol>
 *
 * <p>Both paths enforce tenant scope via the {@link PatientRepository} port, which
 * always includes the {@code clinicalCenterId} in the underlying query. This means
 * a patient in center A cannot be accessed by a user whose JWT tenant is center B,
 * even if they know the synthetic PatientId.
 *
 * // SECURITY: No PHI is exposed — PatientResponse contains only clinical metrics
 * // COMPLIANCE: HIPAA 45 CFR §164.312(a)(1) - Unique user identification enforced via tenant scope
 */
@Service
@Transactional(readOnly = true)
public class GetPatientInteractor implements GetPatientUseCase {

    private static final Logger log = LoggerFactory.getLogger(GetPatientInteractor.class);

    private final PatientRepository patientRepository;
    private final PatientMapper patientMapper;

    public GetPatientInteractor(PatientRepository patientRepository, PatientMapper patientMapper) {
        this.patientRepository = patientRepository;
        this.patientMapper = patientMapper;
    }

    /**
     * {@inheritDoc}
     *
     * <p>If the patient does not exist or belongs to a different tenant, an
     * {@link EntityNotFoundException} is thrown with identical messaging to prevent
     * cross-tenant information leakage.
     */
    @Override
    public PatientResponse getById(PatientId patientId, TenantId clinicalCenterId) {
        log.debug("Fetching patient id={} tenant={}", patientId, clinicalCenterId);

        return patientRepository.findById(patientId, clinicalCenterId)
                .map(patientMapper::toResponse)
                .orElseThrow(() -> new EntityNotFoundException("Patient", patientId.toString()));
    }

    /**
     * {@inheritDoc}
     *
     * <p>Used by the {@code GET /api/v1/patients/me} endpoint for PATIENT role users.
     * The userId comes from the JWT {@code sub} claim. If no patient record is linked
     * to this user account in the given tenant, an {@link EntityNotFoundException} is thrown.
     */
    @Override
    public PatientResponse getByUserId(String userId, TenantId clinicalCenterId) {
        log.debug("Fetching patient by userId={} tenant={}", userId, clinicalCenterId);

        UUID userUuid = UUID.fromString(userId);
        return patientRepository.findByUserId(userUuid, clinicalCenterId)
                .map(patient -> patientMapper.toResponse(patient, userId))
                .orElseThrow(() -> new EntityNotFoundException("Patient", "userId:" + userId));
    }

    @Override
    public List<PatientResponse> listByTenant(TenantId clinicalCenterId, int page, int pageSize) {
        int offset = (Math.max(1, page) - 1) * pageSize;
        log.debug("Listing patients tenant={} page={} size={}", clinicalCenterId, page, pageSize);
        return patientRepository.findAllByTenant(clinicalCenterId, offset, pageSize)
                .stream()
                .map(patientMapper::toResponse)
                .toList();
    }
}
