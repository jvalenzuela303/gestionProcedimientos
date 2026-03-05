package com.bariatric.platform.infrastructure.web.controller;

import com.bariatric.platform.application.dto.request.ScheduleSurgeryRequest;
import com.bariatric.platform.application.dto.response.SurgeryCalendarResponse;
import com.bariatric.platform.application.dto.response.SurgeryResponse;
import com.bariatric.platform.application.usecase.GetSurgeriesUseCase;
import com.bariatric.platform.application.usecase.ScheduleSurgeryUseCase;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import jakarta.validation.Valid;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDate;
import java.util.List;

/**
 * REST controller for surgery scheduling, listing, and calendar management.
 *
 * <p>All endpoints are tenant-scoped: the clinical center is resolved from the JWT
 * tenant_id claim via {@link TenantContextHolder}. No cross-tenant surgery data
 * is ever returned.
 *
 * // SECURITY: All endpoints require DOCTOR or ADMIN role — never exposed to PATIENT role
 * // COMPLIANCE: HIPAA — surgery responses contain no PHI; synthetic IDs only
 */
@RestController
@RequestMapping("/api/v1/surgeries")
public class SurgeryController {

    private final ScheduleSurgeryUseCase scheduleSurgeryUseCase;
    private final GetSurgeriesUseCase getSurgeriesUseCase;

    public SurgeryController(ScheduleSurgeryUseCase scheduleSurgeryUseCase,
                              GetSurgeriesUseCase getSurgeriesUseCase) {
        this.scheduleSurgeryUseCase = scheduleSurgeryUseCase;
        this.getSurgeriesUseCase = getSurgeriesUseCase;
    }

    /**
     * Schedules a new bariatric surgery.
     *
     * @param request the surgery scheduling request (patientId, surgeonId, scheduledAt, type, OR)
     * @return 201 Created with the saved surgery details
     */
    @PostMapping
    @PreAuthorize("hasAnyRole('DOCTOR', 'ADMIN')")
    public ResponseEntity<SurgeryResponse> scheduleSurgery(
            @Valid @RequestBody ScheduleSurgeryRequest request) {
        SurgeryResponse response = scheduleSurgeryUseCase.schedule(request);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    /**
     * Retrieves surgeries within a date range for the current clinical center.
     *
     * <p>Only SCHEDULED and IN_PROGRESS surgeries are returned. Used by the
     * weekly/monthly calendar view in the clinical coordinator interface.
     *
     * @param from start date of the range (inclusive), ISO format YYYY-MM-DD
     * @param to   end date of the range (inclusive), ISO format YYYY-MM-DD
     * @return list of surgeries ordered by scheduled time ascending
     */
    @GetMapping
    @PreAuthorize("hasAnyRole('DOCTOR', 'ADMIN')")
    public ResponseEntity<List<SurgeryResponse>> getSurgeries(
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to) {
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        if (from != null && to != null) {
            return ResponseEntity.ok(getSurgeriesUseCase.getByDateRange(from, to, tenantId));
        }
        // Default: return this week's surgeries
        LocalDate today = LocalDate.now();
        return ResponseEntity.ok(getSurgeriesUseCase.getByDateRange(today, today.plusDays(7), tenantId));
    }

    /**
     * Returns the daily surgery calendar with capacity utilization metrics.
     *
     * <p>Returns all surgeries (any status) for the given date plus the center's
     * configured max daily slots and current usage. Used by clinical coordinators
     * to verify OR capacity before scheduling new procedures.
     *
     * @param date the calendar date to query (ISO format YYYY-MM-DD)
     * @return calendar response with capacity info and surgery list
     */
    @GetMapping("/calendar")
    @PreAuthorize("hasAnyRole('DOCTOR', 'ADMIN')")
    public ResponseEntity<SurgeryCalendarResponse> getCalendar(
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date) {
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        SurgeryCalendarResponse calendar = getSurgeriesUseCase.getCalendar(date, tenantId);
        return ResponseEntity.ok(calendar);
    }
}
