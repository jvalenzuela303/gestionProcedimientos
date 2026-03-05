package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.response.SurgeryCalendarResponse;
import com.bariatric.platform.application.dto.response.SurgeryResponse;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.time.LocalDate;
import java.util.List;

/**
 * Inbound port for retrieving bariatric surgery records.
 *
 * <p>Surgeries are tenant-scoped and contain no PHI — only synthetic identifiers
 * and clinical procedure metadata. Safe to expose to authorized clinical staff.
 *
 * // COMPLIANCE: HIPAA — Surgery records reference patients only by synthetic PatientId
 */
public interface GetSurgeriesUseCase {

    /**
     * Retrieves all surgeries for a specific patient within the current clinical center.
     *
     * <p>Both SCHEDULED and historical (COMPLETED, CANCELLED) surgeries are included.
     * Results are not paginated at this stage; clinical centers typically have a small
     * number of surgeries per patient (1-3 lifetime).
     *
     * @param patientId        the patient whose surgery history is requested
     * @param clinicalCenterId the tenant scope — must match the requesting user's tenant
     * @return list of surgeries for the patient in this center, in no guaranteed order
     */
    List<SurgeryResponse> getSurgeriesForPatient(PatientId patientId, TenantId clinicalCenterId);

    /**
     * Retrieves all surgeries for the current clinical center with pagination.
     *
     * <p>Used by the surgery management list view for clinical coordinators.
     *
     * @param clinicalCenterId the tenant scope
     * @param offset           zero-based page offset
     * @param limit            maximum results per page
     * @return paginated list of surgeries for this center
     */
    List<SurgeryResponse> getAllForTenant(TenantId clinicalCenterId, int offset, int limit);

    /**
     * Retrieves all SCHEDULED or IN_PROGRESS surgeries within a date range for the current tenant.
     *
     * <p>Used by the weekly/monthly calendar view. The date range is interpreted in UTC.
     *
     * @param from             start date of the range (inclusive)
     * @param to               end date of the range (inclusive)
     * @param clinicalCenterId the tenant scope
     * @return list of surgeries in the given range, ordered by scheduled time ascending
     */
    List<SurgeryResponse> getByDateRange(LocalDate from, LocalDate to, TenantId clinicalCenterId);

    /**
     * Retrieves the full daily calendar view for a specific date.
     *
     * <p>Includes all surgeries on the date (all statuses) plus capacity utilization
     * metrics. Used by clinical coordinators to manage OR slot allocation.
     *
     * @param date             the calendar date to query
     * @param clinicalCenterId the tenant scope
     * @return calendar response with capacity info and surgery list
     */
    SurgeryCalendarResponse getCalendar(LocalDate date, TenantId clinicalCenterId);
}
