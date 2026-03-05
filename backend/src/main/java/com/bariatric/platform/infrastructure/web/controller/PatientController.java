package com.bariatric.platform.infrastructure.web.controller;

import com.bariatric.platform.application.dto.request.RegisterPatientRequest;
import com.bariatric.platform.application.dto.request.SelfRegisterPatientRequest;
import com.bariatric.platform.application.dto.response.CandidacyEvaluationResponse;
import com.bariatric.platform.application.dto.response.PatientResponse;
import com.bariatric.platform.application.dto.response.SurgeryResponse;
import com.bariatric.platform.application.usecase.EvaluatePatientCandidacyUseCase;
import com.bariatric.platform.application.usecase.GetPatientUseCase;
import com.bariatric.platform.application.usecase.GetSurgeriesUseCase;
import com.bariatric.platform.application.usecase.RegisterPatientUseCase;
import com.bariatric.platform.application.usecase.SelfRegisterPatientUseCase;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;
import java.util.UUID;

/**
 * REST controller for patient registration and candidacy evaluation endpoints.
 *
 * // SECURITY: No PHI is logged in this controller
 * // COMPLIANCE: HIPAA - PatientResponse DTO contains no plaintext PII
 */
@RestController
@RequestMapping("/api/v1/patients")
public class PatientController {

    private final RegisterPatientUseCase registerPatientUseCase;
    private final SelfRegisterPatientUseCase selfRegisterPatientUseCase;
    private final EvaluatePatientCandidacyUseCase evaluatePatientCandidacyUseCase;
    private final GetPatientUseCase getPatientUseCase;
    private final GetSurgeriesUseCase getSurgeriesUseCase;

    public PatientController(RegisterPatientUseCase registerPatientUseCase,
                              SelfRegisterPatientUseCase selfRegisterPatientUseCase,
                              EvaluatePatientCandidacyUseCase evaluatePatientCandidacyUseCase,
                              GetPatientUseCase getPatientUseCase,
                              GetSurgeriesUseCase getSurgeriesUseCase) {
        this.registerPatientUseCase = registerPatientUseCase;
        this.selfRegisterPatientUseCase = selfRegisterPatientUseCase;
        this.evaluatePatientCandidacyUseCase = evaluatePatientCandidacyUseCase;
        this.getPatientUseCase = getPatientUseCase;
        this.getSurgeriesUseCase = getSurgeriesUseCase;
    }

    /**
     * Doctor/Admin: list all patients in the current clinical center.
     * GET /api/v1/patients?page=1&page_size=20
     *
     * <p>Returns a paginated list of patients in the caller's tenant scope.
     * Response body: {@code {"items": [...], "page": N, "page_size": N}}
     *
     * // SECURITY: No PHI — PatientResponse contains only clinical metrics
     */
    @GetMapping
    @PreAuthorize("hasAnyRole('DOCTOR', 'ADMIN')")
    public ResponseEntity<Map<String, Object>> listPatients(
            @RequestParam(defaultValue = "1") int page,
            @RequestParam(name = "page_size", defaultValue = "20") int pageSize) {
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        List<PatientResponse> items = getPatientUseCase.listByTenant(tenantId, page, pageSize);
        return ResponseEntity.ok(Map.of(
                "items", items,
                "page", page,
                "page_size", pageSize
        ));
    }

    /**
     * Doctor/Admin: register a patient on behalf of them.
     * POST /api/v1/patients
     */
    @PostMapping
    @PreAuthorize("hasAnyRole('DOCTOR', 'ADMIN')")
    public ResponseEntity<PatientResponse> registerPatient(
            @Valid @RequestBody RegisterPatientRequest request) {
        PatientResponse response = registerPatientUseCase.register(request);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    /**
     * PATIENT role self-registration via mobile app.
     * POST /api/v1/patients/self-register
     *
     * <p>Accepts a simplified snake_case payload from the Flutter client.
     * The authenticated user's UUID (JWT sub) is automatically linked to
     * the new patient record, enabling subsequent {@code GET /patients/me}.
     *
     * // SECURITY: Only accessible to PATIENT role
     * // SECURITY: userId taken from JWT, never from request body
     */
    @PostMapping("/self-register")
    @PreAuthorize("hasRole('PATIENT')")
    public ResponseEntity<PatientResponse> selfRegisterPatient(
            @Valid @RequestBody SelfRegisterPatientRequest request) {
        PatientResponse response = selfRegisterPatientUseCase.selfRegister(request);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    /**
     * PATIENT role self-service: retrieve own patient record.
     * GET /api/v1/patients/me
     */
    @GetMapping("/me")
    @PreAuthorize("hasRole('PATIENT')")
    public ResponseEntity<PatientResponse> getMyProfile() {
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        String userId = SecurityContextHolder.getContext().getAuthentication().getName();
        return ResponseEntity.ok(getPatientUseCase.getByUserId(userId, tenantId));
    }

    /**
     * Doctor/Admin: retrieve any patient by synthetic ID.
     * GET /api/v1/patients/{id}
     */
    @GetMapping("/{id}")
    @PreAuthorize("hasAnyRole('DOCTOR', 'ADMIN')")
    public ResponseEntity<PatientResponse> getPatient(@PathVariable UUID id) {
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        return ResponseEntity.ok(getPatientUseCase.getById(PatientId.of(id), tenantId));
    }

    /**
     * Patient or Doctor: list all surgeries for a patient.
     * GET /api/v1/patients/{id}/surgeries
     */
    @GetMapping("/{id}/surgeries")
    @PreAuthorize("hasAnyRole('DOCTOR', 'ADMIN', 'PATIENT')")
    public ResponseEntity<List<SurgeryResponse>> getPatientSurgeries(@PathVariable UUID id) {
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        return ResponseEntity.ok(getSurgeriesUseCase.getSurgeriesForPatient(PatientId.of(id), tenantId));
    }

    @GetMapping("/{id}/candidacy-evaluation")
    @PreAuthorize("hasAnyRole('DOCTOR', 'ADMIN', 'PATIENT')")
    public ResponseEntity<CandidacyEvaluationResponse> evaluateCandidacy(@PathVariable UUID id) {
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        PatientId patientId = PatientId.of(id);
        CandidacyEvaluationResponse response = evaluatePatientCandidacyUseCase.evaluate(patientId, tenantId);
        return ResponseEntity.ok(response);
    }
}
