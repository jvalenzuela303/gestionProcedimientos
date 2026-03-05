package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.response.ClinicalRecordResponse;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.util.List;

/**
 * Inbound port for retrieving a patient's clinical records.
 *
 * <p>Clinical records are append-only and versioned. This use case returns
 * the full chronological history for a patient within a clinical center.
 *
 * <p>The {@code evolutionText} field in each response contains PHI (the clinical note).
 * Access is restricted to DOCTOR and ADMIN roles at the controller layer.
 *
 * // SECURITY: Returned responses contain evolutionText (PHI) — must not be logged or cached
 * // COMPLIANCE: HIPAA 45 CFR §164.312(e)(1) - Transmission security: HTTPS only
 */
public interface GetClinicalRecordsUseCase {

    /**
     * Retrieves all clinical record versions for a patient within a clinical center,
     * ordered chronologically (oldest version first).
     *
     * @param patientId        the patient whose records are requested
     * @param clinicalCenterId the tenant scope — must match the requesting user's tenant
     * @return ordered list of all clinical record versions for this patient
     */
    List<ClinicalRecordResponse> getRecords(PatientId patientId, TenantId clinicalCenterId);
}
