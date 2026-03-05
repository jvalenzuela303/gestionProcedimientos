package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.response.CenterKpisResponse;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.time.LocalDate;

/**
 * Inbound port for retrieving clinical center KPIs and analytics.
 *
 * <p>Aggregates operational metrics for a clinical center across a specified
 * date range. All statistics are de-identified — no individual patient data
 * is exposed; only aggregate counts and rates are returned.
 *
 * <p>Results are computed from the analytics views defined in V4 migration:
 * {@code v_monthly_surgery_trends} and {@code v_dropout_cohort_analysis}.
 *
 * // COMPLIANCE: HIPAA §164.514(b) - De-identification: aggregate statistics with
 *                minimum cell size of 5 patients to prevent re-identification.
 */
public interface GetCenterKpisUseCase {

    /**
     * Retrieves the KPI summary for a clinical center over a date range.
     *
     * @param clinicalCenterId the tenant whose KPIs to retrieve
     * @param from             start of the reporting period (inclusive)
     * @param to               end of the reporting period (inclusive)
     * @return the KPI summary
     */
    CenterKpisResponse getKpis(TenantId clinicalCenterId, LocalDate from, LocalDate to);
}
