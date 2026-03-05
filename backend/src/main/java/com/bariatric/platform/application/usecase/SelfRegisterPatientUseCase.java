package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.request.SelfRegisterPatientRequest;
import com.bariatric.platform.application.dto.response.PatientResponse;

/**
 * Use case port for patient self-registration via the mobile app.
 *
 * <p>Unlike {@link RegisterPatientUseCase} (which is for doctor/admin), this use case
 * is invoked when a PATIENT authenticates for the first time and creates their own
 * profile. The authenticated user's UUID is taken from the JWT {@code sub} claim
 * and automatically linked to the newly created patient record.
 *
 * // SECURITY: userId is extracted from the JWT — never trusted from the request body
 */
public interface SelfRegisterPatientUseCase {

    /**
     * Registers a patient using self-reported data from the mobile app.
     *
     * <p>After persisting the patient aggregate, this method links the patient record
     * to the authenticated user account so that subsequent calls to
     * {@code GET /api/v1/patients/me} resolve correctly.
     *
     * @param request the self-registration payload from the Flutter client
     * @return a non-PHI {@link PatientResponse} safe to return to the mobile client
     */
    PatientResponse selfRegister(SelfRegisterPatientRequest request);
}
