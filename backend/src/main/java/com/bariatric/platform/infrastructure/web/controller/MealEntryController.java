package com.bariatric.platform.infrastructure.web.controller;

import com.bariatric.platform.application.dto.request.AddMealEntryRequest;
import com.bariatric.platform.application.dto.response.MealEntryResponse;
import com.bariatric.platform.application.usecase.AddMealEntryUseCase;
import com.bariatric.platform.application.usecase.GetMealEntriesUseCase;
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
 * REST controller for individual meal entry logging (Phase 6 — Nutrition).
 *
 * <p>Endpoints under /api/v1/patients/{patientId}/nutrition/meals allow
 * patients and clinicians to record and query individual food items per day.
 *
 * // COMPLIANCE: HIPAA — food names are clinical PHI; never log in full text
 */
@RestController
@RequestMapping("/api/v1/patients/{patientId}/nutrition/meals")
public class MealEntryController {

    private final AddMealEntryUseCase addMealEntryUseCase;
    private final GetMealEntriesUseCase getMealEntriesUseCase;

    public MealEntryController(AddMealEntryUseCase addMealEntryUseCase,
                                GetMealEntriesUseCase getMealEntriesUseCase) {
        this.addMealEntryUseCase = addMealEntryUseCase;
        this.getMealEntriesUseCase = getMealEntriesUseCase;
    }

    /**
     * Logs a food/meal entry for the patient.
     * POST /api/v1/patients/{patientId}/nutrition/meals
     * Roles: PATIENT, NURSE, DOCTOR, ADMIN
     */
    @PostMapping
    @PreAuthorize("hasAnyRole('PATIENT', 'NURSE', 'DOCTOR', 'ADMIN')")
    public ResponseEntity<MealEntryResponse> addMealEntry(
            @PathVariable UUID patientId,
            @Valid @RequestBody AddMealEntryRequest request) {

        TenantId tenantId = TenantContextHolder.requireCurrentTenant();

        LocalDate logDate = (request.logDate() != null && !request.logDate().isBlank())
                ? LocalDate.parse(request.logDate())
                : LocalDate.now();

        MealEntryResponse response = addMealEntryUseCase.execute(
                patientId,
                tenantId.value(),
                logDate,
                request.mealType(),
                request.foodName(),
                request.quantity(),
                request.notes()
        );

        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    /**
     * Returns meal entries for the patient on a given date.
     * GET /api/v1/patients/{patientId}/nutrition/meals?date=YYYY-MM-DD
     * Defaults to today if date is omitted.
     * Roles: PATIENT, NURSE, DOCTOR, ADMIN
     */
    @GetMapping
    @PreAuthorize("hasAnyRole('PATIENT', 'NURSE', 'DOCTOR', 'ADMIN')")
    public ResponseEntity<List<MealEntryResponse>> getMealEntries(
            @PathVariable UUID patientId,
            @RequestParam(required = false) LocalDate date) {

        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        LocalDate effectiveDate = date != null ? date : LocalDate.now();

        return ResponseEntity.ok(
                getMealEntriesUseCase.execute(patientId, tenantId.value(), effectiveDate)
        );
    }
}
