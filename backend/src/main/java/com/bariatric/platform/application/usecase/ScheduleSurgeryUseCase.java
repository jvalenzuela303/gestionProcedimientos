package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.request.ScheduleSurgeryRequest;
import com.bariatric.platform.application.dto.response.SurgeryResponse;

/**
 * Inbound port for the surgery scheduling use case.
 *
 * <p>Surgery scheduling enforces:
 * <ul>
 *   <li>Patient must be in SURGERY_SCHEDULED lifecycle stage (or advancing to it)</li>
 *   <li>Daily capacity limit for the clinical center must not be exceeded</li>
 *   <li>The surgeon must be assigned to the clinical center</li>
 *   <li>No OR slot conflicts (same OR, same time)</li>
 * </ul>
 *
 * // COMPLIANCE: HIPAA - Surgery record is PHI-adjacent; audited on creation
 */
public interface ScheduleSurgeryUseCase {

    /**
     * Schedules a bariatric surgery within the authenticated clinical center.
     *
     * @param request the surgery scheduling request
     * @return the created surgery response DTO
     */
    SurgeryResponse schedule(ScheduleSurgeryRequest request);
}
