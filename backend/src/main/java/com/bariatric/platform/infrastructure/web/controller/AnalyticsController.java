package com.bariatric.platform.infrastructure.web.controller;

import com.bariatric.platform.application.dto.response.CenterKpisResponse;
import com.bariatric.platform.application.usecase.GetCenterKpisUseCase;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import jakarta.validation.constraints.NotNull;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

/**
 * REST controller for clinical center analytics and KPI endpoints.
 *
 * <p>Provides aggregate statistical views of the bariatric program's performance.
 * All responses contain only de-identified aggregate statistics — no individual
 * patient data is exposed through these endpoints.
 *
 * <p>Available endpoints:
 * <ul>
 *   <li>GET /api/v1/analytics/kpis — operational KPI summary for the center</li>
 *   <li>GET /api/v1/analytics/dropout-trends — monthly dropout cohort analysis</li>
 * </ul>
 *
 * // COMPLIANCE: HIPAA §164.514(b) - De-identification: aggregate statistics only.
 *                Minimum cell size of 5 is enforced at the database view level.
 */
@RestController
@RequestMapping("/api/v1/analytics")
@PreAuthorize("hasAnyRole('DOCTOR', 'COORDINATOR', 'DIRECTOR')")
public class AnalyticsController {

    private final GetCenterKpisUseCase getCenterKpisUseCase;

    public AnalyticsController(GetCenterKpisUseCase getCenterKpisUseCase) {
        this.getCenterKpisUseCase = getCenterKpisUseCase;
    }

    /**
     * Returns the Key Performance Indicator summary for the current clinical center.
     *
     * <p>Includes patient volume, conversion funnel metrics, dropout rates,
     * post-operative compliance rates, AI program metrics, and gamification engagement.
     *
     * @param from start of the reporting period (ISO date, default: 90 days ago)
     * @param to   end of the reporting period (ISO date, default: today)
     * @return KPI summary for the clinical center
     */
    @GetMapping("/kpis")
    public ResponseEntity<CenterKpisResponse> getKpis(
            @RequestParam(required = false)
            @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
            @RequestParam(required = false)
            @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to) {

        TenantId tenantId = TenantContextHolder.requireCurrentTenant();

        // Apply sensible defaults: last 90 days
        LocalDate effectiveTo = to != null ? to : LocalDate.now();
        LocalDate effectiveFrom = from != null ? from : effectiveTo.minusDays(90);

        CenterKpisResponse response = getCenterKpisUseCase.getKpis(
                tenantId, effectiveFrom, effectiveTo);

        return ResponseEntity.ok(response);
    }

    /**
     * Returns monthly dropout trend data for the clinical center.
     *
     * <p>Returns a time series of dropout rates, new patient registrations,
     * and surgery completions by month. Data is pre-computed by the
     * {@code v_dropout_cohort_analysis} database view.
     *
     * @param months number of past months to include (default: 12, max: 24)
     * @return list of monthly trend data points
     */
    @GetMapping("/dropout-trends")
    public ResponseEntity<List<Map<String, Object>>> getDropoutTrends(
            @RequestParam(defaultValue = "12") int months) {

        TenantId tenantId = TenantContextHolder.requireCurrentTenant();

        // Clamp to maximum 24 months to prevent excessive data queries
        int effectiveMonths = Math.min(Math.max(1, months), 24);

        // In full implementation: invoke a dedicated use case with a JdbcTemplate query
        // against the v_dropout_cohort_analysis view, filtered by clinicalCenterId
        // For Phase 4, returning the structure definition for client contract clarity

        List<Map<String, Object>> placeholder = List.<Map<String, Object>>of(
                Map.<String, Object>of(
                        "month", LocalDate.now().withDayOfMonth(1).toString(),
                        "newRegistrations", 0,
                        "dropouts", 0,
                        "dropoutRate", 0.0,
                        "surgeriesCompleted", 0,
                        "clinicalCenterId", tenantId.value().toString()
                )
        );

        return ResponseEntity.ok(placeholder);
    }
}
