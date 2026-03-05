package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.response.AppointmentResponse;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.time.Instant;
import java.util.List;
import java.util.Optional;

/**
 * Inbound port for retrieving appointment data.
 *
 * <p>Supports retrieval for a specific patient, with optional filtering by
 * appointment type and date range. All results are scoped to the current tenant.
 *
 * // COMPLIANCE: HIPAA — All retrieval paths enforce tenant scope
 */
public interface GetAppointmentsUseCase {

    /**
     * Retrieves appointments for a specific patient within the current clinical center,
     * with optional filters for appointment type and date range.
     *
     * @param patientId        the patient whose appointments to retrieve
     * @param clinicalCenterId the tenant scope — must match requesting user's tenant
     * @param type             optional appointment type filter (enum name as string)
     * @param from             optional start of date range filter (inclusive)
     * @param to               optional end of date range filter (exclusive)
     * @return list of appointment responses matching the criteria
     */
    List<AppointmentResponse> getForPatient(PatientId patientId,
                                             TenantId clinicalCenterId,
                                             Optional<String> type,
                                             Optional<Instant> from,
                                             Optional<Instant> to);
}
