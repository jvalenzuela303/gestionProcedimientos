package com.bariatric.platform.domain.port.out;

import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.model.surgery.Surgery;
import com.bariatric.platform.domain.model.surgery.SurgeryId;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

/**
 * Output port for surgery persistence and capacity query operations.
 *
 * <p>Surgery scheduling is constrained by daily capacity limits per clinical center.
 * The {@link #countByDate} method is the key query for capacity enforcement, and its
 * result must be evaluated transactionally to prevent race conditions in concurrent
 * surgery scheduling scenarios.
 *
 * // COMPLIANCE: HIPAA - Surgery records are PHI-adjacent and must remain tenant-scoped
 */
public interface SurgeryRepository {

    /**
     * Persists a new or updated surgery aggregate.
     *
     * @param surgery the surgery to persist
     * @return the persisted surgery
     */
    Surgery save(Surgery surgery);

    /**
     * Finds a surgery by its ID within a specific clinical center.
     *
     * @param surgeryId        the surgery identifier
     * @param clinicalCenterId the tenant scope
     * @return an Optional containing the surgery if found
     */
    Optional<Surgery> findById(SurgeryId surgeryId, TenantId clinicalCenterId);

    /**
     * Retrieves all surgeries for a specific patient within a clinical center.
     *
     * @param patientId        the patient whose surgeries are requested
     * @param clinicalCenterId the tenant scope
     * @return list of surgeries for this patient in this center
     */
    List<Surgery> findByPatientId(PatientId patientId, TenantId clinicalCenterId);

    /**
     * Retrieves all surgeries scheduled for a specific date within a clinical center.
     *
     * @param clinicalCenterId the tenant scope
     * @param date             the date to query
     * @return list of surgeries on the given date
     */
    List<Surgery> findByDate(TenantId clinicalCenterId, LocalDate date);

    /**
     * Counts the number of active (non-cancelled) surgery capacity slots consumed
     * on a specific date within a clinical center.
     *
     * <p>This count sums the {@code capacitySlot} values (not surgery count) to account
     * for revision surgeries that consume 2 slots. This is the value compared against
     * {@code maxDailySurgeries} for capacity enforcement.
     *
     * @param clinicalCenterId the tenant scope
     * @param date             the date to check capacity for
     * @return total capacity slots consumed on that date
     */
    int countCapacitySlotsUsed(TenantId clinicalCenterId, LocalDate date);

    /**
     * Retrieves all surgeries for a clinical center with pagination.
     *
     * @param clinicalCenterId the tenant scope
     * @param offset           zero-based page offset
     * @param limit            maximum results
     * @return list of surgeries in the given tenant
     */
    List<Surgery> findAllByTenant(TenantId clinicalCenterId, int offset, int limit);

    /**
     * Retrieves all surgeries for a clinical center with SCHEDULED or IN_PROGRESS status
     * within a date range (inclusive), ordered by scheduled time ascending.
     *
     * <p>Used by the surgery calendar view to render the weekly/monthly agenda.
     *
     * @param clinicalCenterId the tenant scope
     * @param from             start date of the range (inclusive), UTC
     * @param to               end date of the range (inclusive), UTC
     * @return list of active surgeries in the given date range
     */
    List<Surgery> findByDateRangeAndCenter(LocalDate from, LocalDate to, TenantId clinicalCenterId);

    /**
     * Retrieves all surgeries for a clinical center on a specific date, regardless of status.
     *
     * <p>Used by the daily calendar view and capacity calculation.
     *
     * @param clinicalCenterId the tenant scope
     * @param date             the date to query, interpreted as UTC date
     * @return list of all surgeries on the given date for this center
     */
    List<Surgery> findByDateAndCenter(LocalDate date, TenantId clinicalCenterId);
}
