package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.response.ClinicalRecordResponse;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.math.BigDecimal;
import java.util.List;

/**
 * Inbound port for recording post-operative follow-up visits.
 *
 * <p>Post-operative follow-up is critical for long-term bariatric success.
 * This use case:
 * <ul>
 *   <li>Records a POST_OP_FOLLOWUP clinical record entry</li>
 *   <li>Updates the patient's anthropometric data (current weight)</li>
 *   <li>Advances lifecycle stage if still in SURGERY_SCHEDULED</li>
 *   <li>Calculates and records % excess weight loss (%EWL)</li>
 * </ul>
 */
public interface PostOperativeFollowUpUseCase {

    /**
     * Records a post-operative follow-up visit for a patient.
     *
     * @param patientId        the patient being followed up
     * @param clinicalCenterId the tenant scope
     * @param currentWeightKg  the patient's current weight in kg at this visit
     * @param evolutionText    the clinical notes for this follow-up visit
     * @param digitalSignature the doctor's digital signature for this record
     * @return the created follow-up clinical record response
     */
    ClinicalRecordResponse recordFollowUp(PatientId patientId, TenantId clinicalCenterId,
                                           BigDecimal currentWeightKg, String evolutionText,
                                           String digitalSignature);

    /**
     * Retrieves all post-operative follow-up records for a patient.
     *
     * @param patientId        the patient whose follow-ups are requested
     * @param clinicalCenterId the tenant scope
     * @return list of post-operative follow-up clinical record responses
     */
    List<ClinicalRecordResponse> getFollowUps(PatientId patientId, TenantId clinicalCenterId);
}
