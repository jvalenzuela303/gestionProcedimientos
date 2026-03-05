package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.response.PreOpWorkupResponse;

import java.util.UUID;

/**
 * Inbound port: retrieve pre-operative workup checklist for a patient.
 *
 * <p>If the patient has no items yet (first access), the interactor will
 * generate the IFSO-standard 10-item set automatically.
 */
public interface GetPreOpWorkupUseCase {

    /**
     * Returns the full pre-op workup checklist for the given patient.
     *
     * @param patientId the patient
     * @param tenantId  the clinical center (tenant)
     * @return response DTO with item list and completion summary
     */
    PreOpWorkupResponse execute(UUID patientId, UUID tenantId);
}
