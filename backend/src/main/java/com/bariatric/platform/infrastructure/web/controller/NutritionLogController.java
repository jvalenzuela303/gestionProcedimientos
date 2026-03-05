package com.bariatric.platform.infrastructure.web.controller;

import com.bariatric.platform.application.dto.request.LogNutritionRequest;
import com.bariatric.platform.application.dto.response.NutritionLogResponse;
import com.bariatric.platform.application.usecase.GetNutritionLogsUseCase;
import com.bariatric.platform.application.usecase.LogNutritionUseCase;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * REST controller for nutritional adherence tracking.
 *
 * <p>Endpoints under /api/v1/patients/{patientId}/nutrition track
 * daily dietary adherence for post-operative bariatric patients.
 *
 * // COMPLIANCE: HIPAA — observations may contain clinical data; never log
 */
@RestController
@RequestMapping("/api/v1/patients/{patientId}/nutrition")
public class NutritionLogController {

    private final LogNutritionUseCase logNutritionUseCase;
    private final GetNutritionLogsUseCase getNutritionLogsUseCase;

    public NutritionLogController(LogNutritionUseCase logNutritionUseCase,
                                   GetNutritionLogsUseCase getNutritionLogsUseCase) {
        this.logNutritionUseCase = logNutritionUseCase;
        this.getNutritionLogsUseCase = getNutritionLogsUseCase;
    }

    /**
     * Logs or updates a patient's daily nutritional adherence.
     * POST /api/v1/patients/{patientId}/nutrition
     * Required role: PATIENT, NURSE, DOCTOR
     */
    @PostMapping
    @PreAuthorize("hasAnyRole('PATIENT', 'NURSE', 'DOCTOR', 'ADMIN')")
    public ResponseEntity<NutritionLogResponse> logNutrition(
            @PathVariable UUID patientId,
            @Valid @RequestBody LogNutritionRequest request) {
        NutritionLogResponse response = logNutritionUseCase.log(PatientId.of(patientId), request);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    /**
     * Retrieves nutritional adherence history for a patient.
     * GET /api/v1/patients/{patientId}/nutrition?from=YYYY-MM-DD&to=YYYY-MM-DD
     * Required role: PATIENT, NURSE, DOCTOR, ADMIN
     */
    @GetMapping
    @PreAuthorize("hasAnyRole('PATIENT', 'NURSE', 'DOCTOR', 'ADMIN')")
    public ResponseEntity<List<NutritionLogResponse>> getNutritionLogs(
            @PathVariable UUID patientId,
            @RequestParam(required = false) LocalDate from,
            @RequestParam(required = false) LocalDate to) {
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        LocalDate effectiveFrom = from != null ? from : LocalDate.now().minusDays(30);
        LocalDate effectiveTo = to != null ? to : LocalDate.now();
        List<NutritionLogResponse> logs = getNutritionLogsUseCase.getLogs(
                PatientId.of(patientId), tenantId, effectiveFrom, effectiveTo);
        return ResponseEntity.ok(logs);
    }
}
