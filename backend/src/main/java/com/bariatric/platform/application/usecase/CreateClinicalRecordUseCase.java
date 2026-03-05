package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.request.CreateClinicalRecordRequest;
import com.bariatric.platform.application.dto.response.ClinicalRecordResponse;

/**
 * Inbound port for creating clinical record entries.
 *
 * <p>Clinical records are append-only: each invocation creates a NEW version entry.
 * Existing records are never modified. The version chain provides a complete
 * tamper-evident audit trail of all clinical documentation.
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.312(c)(2) - Mechanism to authenticate electronic PHI
 */
public interface CreateClinicalRecordUseCase {

    /**
     * Creates a new clinical record entry (or new version of an existing chain).
     *
     * @param request the clinical record creation request with evolution text and metadata
     * @return the created clinical record response DTO
     */
    ClinicalRecordResponse create(CreateClinicalRecordRequest request);
}
