package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.response.CenterKpisResponse;
import com.bariatric.platform.application.usecase.GetCenterKpisUseCase;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import io.micrometer.core.annotation.Timed;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.Map;
import java.util.UUID;

/**
 * Use case interactor for retrieving clinical center KPI analytics.
 *
 * <p>Calls the {@code fn_get_center_kpis(UUID, DATE, DATE)} PostgreSQL function
 * defined in V4 migration, which computes aggregate statistics from the events
 * and analytics materialized views. All results are de-identified aggregate
 * counts and rates — no individual patient data is included.
 *
 * <p>The function is called via {@link JdbcTemplate} with a direct SQL call,
 * avoiding any JPA entity mapping overhead for this analytics-only query path.
 *
 * <p>For high-traffic deployments, consider caching the KPI response in Redis
 * with key pattern {@code kpis:{tenantId}:{from}:{to}} and TTL of 5 minutes.
 * Invalidation should occur on any surgery status change or patient registration.
 *
 * // COMPLIANCE: HIPAA §164.514(b) — De-identification: only aggregate statistics
 *                with minimum cell size of 5 are returned, preventing re-identification.
 */
@Service
public class GetCenterKpisInteractor implements GetCenterKpisUseCase {

    private static final Logger log = LoggerFactory.getLogger(GetCenterKpisInteractor.class);

    private final JdbcTemplate jdbcTemplate;

    public GetCenterKpisInteractor(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    /**
     * {@inheritDoc}
     *
     * <p>Invokes {@code fn_get_center_kpis} and maps the single-row result set
     * into a {@link CenterKpisResponse}. Read-only transaction is used to
     * provide a consistent snapshot across the function's internal queries.
     *
     * @param clinicalCenterId the tenant whose KPIs to retrieve
     * @param from             start of the reporting period (inclusive)
     * @param to               end of the reporting period (inclusive)
     * @return the KPI summary for the clinical center
     */
    @Override
    @Transactional(readOnly = true)
    @Timed(value = "bariatric.usecase.analytics.kpis",
           description = "Time to compute center KPIs via PostgreSQL analytics function")
    public CenterKpisResponse getKpis(TenantId clinicalCenterId, LocalDate from, LocalDate to) {

        // SECURITY: Verify caller tenant matches the requested tenant
        TenantId currentTenant = TenantContextHolder.requireCurrentTenant();
        if (!currentTenant.equals(clinicalCenterId)) {
            String userId = org.springframework.security.core.context.SecurityContextHolder
                    .getContext().getAuthentication() != null
                    ? org.springframework.security.core.context.SecurityContextHolder.getContext().getAuthentication().getName()
                    : "unknown";
            throw new com.bariatric.platform.domain.exception.TenantAccessViolationException(
                    userId,
                    currentTenant.value().toString(),
                    clinicalCenterId.value().toString());
        }

        UUID centerId = clinicalCenterId.value();
        log.info("Computing KPIs for center={} from={} to={}", centerId, from, to);

        // Call the PostgreSQL analytics function defined in V4 migration
        // The function returns a single row with all KPI fields
        Map<String, Object> row = jdbcTemplate.queryForMap(
                "SELECT * FROM fn_get_center_kpis(?::uuid, ?::date, ?::date)",
                centerId.toString(), from, to);

        return mapRowToResponse(row, clinicalCenterId, from, to);
    }

    // -------------------------------------------------------------------------
    // Private helpers
    // -------------------------------------------------------------------------

    /**
     * Maps the single-row result from {@code fn_get_center_kpis} to a response DTO.
     *
     * <p>All numeric conversions use null-safe helpers to prevent NPEs from
     * nullable aggregate function results (e.g., AVG returns null when count = 0).
     *
     * @param row              the JDBC result row from the analytics function
     * @param clinicalCenterId the tenant for the response
     * @param from             the reporting period start
     * @param to               the reporting period end
     * @return populated CenterKpisResponse
     */
    private CenterKpisResponse mapRowToResponse(Map<String, Object> row,
                                                  TenantId clinicalCenterId,
                                                  LocalDate from,
                                                  LocalDate to) {
        return new CenterKpisResponse(
                clinicalCenterId.value(),
                from,
                to,
                toInt(row.get("total_patients")),
                toInt(row.get("in_evaluation_count")),
                toInt(row.get("eligible_count")),
                toDouble(row.get("surgery_conversion_rate")),
                toDouble(row.get("avg_days_registration_to_surgery")),
                toDouble(row.get("dropout_rate")),
                toDouble(row.get("high_risk_dropout_rate")),
                toDouble(row.get("postop_3month_compliance_rate")),
                toDouble(row.get("postop_12month_compliance_rate")),
                toInt(row.get("total_ai_recommendations")),
                toInt(row.get("ai_recommendations_reviewed")),
                toDouble(row.get("ai_review_within_24h_rate")),
                toDouble(row.get("avg_points_per_active_patient")),
                toDouble(row.get("seven_day_streak_rate"))
        );
    }

    /**
     * Null-safe conversion of a JDBC result column to int.
     * Returns 0 if the value is null (handles COUNT/SUM with no matching rows).
     */
    private int toInt(Object value) {
        if (value == null) return 0;
        if (value instanceof Number n) return n.intValue();
        try { return Integer.parseInt(value.toString()); } catch (NumberFormatException e) { return 0; }
    }

    /**
     * Null-safe conversion of a JDBC result column to double.
     * Returns 0.0 if the value is null (handles AVG/RATE with no matching rows).
     */
    private double toDouble(Object value) {
        if (value == null) return 0.0;
        if (value instanceof Number n) return n.doubleValue();
        if (value instanceof BigDecimal bd) return bd.doubleValue();
        try { return Double.parseDouble(value.toString()); } catch (NumberFormatException e) { return 0.0; }
    }
}
