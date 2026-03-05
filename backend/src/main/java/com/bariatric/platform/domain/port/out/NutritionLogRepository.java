package com.bariatric.platform.domain.port.out;

import com.bariatric.platform.domain.model.nutrition.NutritionLog;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

/**
 * Output port for nutrition log persistence operations.
 *
 * <p>Nutrition logs are keyed on {@code (patient_id, log_date)} — only one entry
 * per patient per day is allowed. The {@link #findByPatientAndDate} method is used
 * to check for an existing entry before deciding whether to insert or update.
 *
 * // COMPLIANCE: HIPAA — Nutritional data is health information; all queries must
 *               include clinicalCenterId for tenant isolation.
 */
public interface NutritionLogRepository {

    /**
     * Persists a new nutrition log or updates an existing one for the same patient/date.
     *
     * @param log the nutrition log to save
     * @return the persisted nutrition log
     */
    NutritionLog save(NutritionLog log);

    /**
     * Retrieves all nutrition logs for a patient within a date range.
     *
     * @param patientId        the patient
     * @param clinicalCenterId the tenant scope — MANDATORY
     * @param from             start date inclusive
     * @param to               end date inclusive
     * @return list of nutrition logs ordered by logDate descending
     */
    List<NutritionLog> findByPatientId(PatientId patientId, TenantId clinicalCenterId,
                                        LocalDate from, LocalDate to);

    /**
     * Finds a specific nutrition log entry for a patient on a given date.
     *
     * <p>Used to check for an existing entry before deciding whether to insert or update,
     * preserving the "one entry per patient per day" invariant.
     *
     * @param patientId        the patient
     * @param date             the calendar date
     * @param clinicalCenterId the tenant scope — MANDATORY
     * @return Optional containing the log entry if it exists
     */
    Optional<NutritionLog> findByPatientAndDate(PatientId patientId, LocalDate date,
                                                  TenantId clinicalCenterId);
}
