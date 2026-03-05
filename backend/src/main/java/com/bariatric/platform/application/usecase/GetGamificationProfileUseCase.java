package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.response.GamificationResponse;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

/**
 * Inbound port for retrieving a patient's gamification profile.
 *
 * <p>Returns the current engagement state: total points, tier, streak days,
 * earned badges, and recent event history.
 */
public interface GetGamificationProfileUseCase {

    /**
     * Retrieves the full gamification profile for a patient.
     *
     * @param patientId        the patient whose profile to retrieve
     * @param clinicalCenterId the tenant scope
     * @return the gamification profile
     */
    GamificationResponse getProfile(PatientId patientId, TenantId clinicalCenterId);
}
