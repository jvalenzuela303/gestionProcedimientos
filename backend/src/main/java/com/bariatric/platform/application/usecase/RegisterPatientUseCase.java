package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.request.RegisterPatientRequest;
import com.bariatric.platform.application.dto.response.PatientResponse;

/**
 * Inbound port for the patient registration use case.
 *
 * <p>Patient registration is the entry point to the bariatric care pathway.
 * During registration:
 * <ol>
 *   <li>PII is tokenized via the vault before any persistence occurs</li>
 *   <li>Anthropometric data is validated and BMI is calculated</li>
 *   <li>Digital consent is recorded with cryptographic anchoring</li>
 *   <li>Patient is assigned to the requesting user's clinical center (tenant)</li>
 *   <li>An audit log entry is created</li>
 * </ol>
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.502 - Minimum necessary PHI at point of intake
 */
public interface RegisterPatientUseCase {

    /**
     * Registers a new patient in the bariatric platform for the authenticated
     * clinical center.
     *
     * @param request the validated registration request with patient data
     * @return a response DTO containing the new patient's synthetic ID and non-PHI fields
     */
    PatientResponse register(RegisterPatientRequest request);
}
