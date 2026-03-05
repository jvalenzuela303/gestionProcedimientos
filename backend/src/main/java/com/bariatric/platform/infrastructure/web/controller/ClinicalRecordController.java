package com.bariatric.platform.infrastructure.web.controller;

import com.bariatric.platform.application.dto.request.CreateClinicalRecordRequest;
import com.bariatric.platform.application.dto.response.ClinicalRecordResponse;
import com.bariatric.platform.application.usecase.CreateClinicalRecordUseCase;
import com.bariatric.platform.application.usecase.GetClinicalRecordsUseCase;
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
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

/**
 * REST controller for clinical record creation and retrieval.
 *
 * // SECURITY: evolutionText in responses is PHI — must only reach authorized clients
 * // COMPLIANCE: HIPAA 45 CFR §164.312(e)(1) - Transmission security
 */
@RestController
@RequestMapping("/api/v1/patients/{patientId}/records")
public class ClinicalRecordController {

    private final CreateClinicalRecordUseCase createClinicalRecordUseCase;
    private final GetClinicalRecordsUseCase getClinicalRecordsUseCase;

    public ClinicalRecordController(CreateClinicalRecordUseCase createClinicalRecordUseCase,
                                     GetClinicalRecordsUseCase getClinicalRecordsUseCase) {
        this.createClinicalRecordUseCase = createClinicalRecordUseCase;
        this.getClinicalRecordsUseCase = getClinicalRecordsUseCase;
    }

    @PostMapping
    @PreAuthorize("hasAnyRole('DOCTOR', 'ADMIN')")
    public ResponseEntity<ClinicalRecordResponse> createRecord(
            @PathVariable UUID patientId,
            @Valid @RequestBody CreateClinicalRecordRequest request) {
        if (!patientId.equals(request.patientId())) {
            return ResponseEntity.badRequest().build();
        }
        ClinicalRecordResponse response = createClinicalRecordUseCase.create(request);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    @GetMapping
    @PreAuthorize("hasAnyRole('DOCTOR', 'ADMIN')")
    public ResponseEntity<List<ClinicalRecordResponse>> getRecords(@PathVariable UUID patientId) {
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        List<ClinicalRecordResponse> records = getClinicalRecordsUseCase.getRecords(
                PatientId.of(patientId), tenantId);
        return ResponseEntity.ok(records);
    }
}
