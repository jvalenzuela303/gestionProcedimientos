package com.bariatric.platform.infrastructure.web.controller;

import com.bariatric.platform.application.dto.request.ConfirmWorkupItemRequest;
import com.bariatric.platform.application.dto.response.PreOpWorkupResponse;
import com.bariatric.platform.application.usecase.ConfirmWorkupItemUseCase;
import com.bariatric.platform.application.usecase.GetPreOpWorkupUseCase;
import com.bariatric.platform.application.usecase.ReportWorkupItemUseCase;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.UUID;

/**
 * REST controller for Phase 3 — pre-operative workup checklist.
 *
 * <p>Endpoints:
 * <ul>
 *   <li>GET  /api/v1/patients/{patientId}/pre-op-workup — list items + summary</li>
 *   <li>POST /api/v1/patients/{patientId}/pre-op-workup/items/{itemId}/report — patient self-report</li>
 *   <li>PUT  /api/v1/patients/{patientId}/pre-op-workup/items/{itemId}/confirm — doctor confirm</li>
 * </ul>
 *
 * // SECURITY: Tenant isolation via JWT + TenantContextHolder on every request
 */
@RestController
@RequestMapping("/api/v1/patients/{patientId}/pre-op-workup")
public class PreOpWorkupController {

    private final GetPreOpWorkupUseCase getWorkupUseCase;
    private final ReportWorkupItemUseCase reportItemUseCase;
    private final ConfirmWorkupItemUseCase confirmItemUseCase;

    public PreOpWorkupController(GetPreOpWorkupUseCase getWorkupUseCase,
                                  ReportWorkupItemUseCase reportItemUseCase,
                                  ConfirmWorkupItemUseCase confirmItemUseCase) {
        this.getWorkupUseCase = getWorkupUseCase;
        this.reportItemUseCase = reportItemUseCase;
        this.confirmItemUseCase = confirmItemUseCase;
    }

    /**
     * Retrieves the pre-op workup checklist for a patient.
     * Lazily initializes the IFSO standard set on first access.
     *
     * @param patientId the patient UUID
     * @return workup checklist with status summary
     */
    @GetMapping
    @PreAuthorize("hasAnyRole('DOCTOR', 'PATIENT', 'ADMIN')")
    public ResponseEntity<PreOpWorkupResponse> getWorkup(
            @PathVariable UUID patientId) {
        UUID tenantId = TenantContextHolder.requireCurrentTenant().value();
        PreOpWorkupResponse response = getWorkupUseCase.execute(patientId, tenantId);
        return ResponseEntity.ok(response);
    }

    /**
     * Patient self-reports a workup item as completed.
     * Changes status: PENDING → PATIENT_REPORTED.
     *
     * @param patientId the patient UUID
     * @param itemId    the item UUID
     * @return 204 No Content on success
     */
    @PostMapping("/items/{itemId}/report")
    @PreAuthorize("hasAnyRole('PATIENT', 'DOCTOR', 'ADMIN')")
    public ResponseEntity<Void> reportItem(
            @PathVariable UUID patientId,
            @PathVariable UUID itemId) {
        UUID tenantId = TenantContextHolder.requireCurrentTenant().value();
        reportItemUseCase.execute(patientId, itemId, tenantId);
        return ResponseEntity.noContent().build();
    }

    /**
     * Doctor confirms a workup item.
     * Changes status: any → CONFIRMED.
     *
     * @param patientId the patient UUID
     * @param itemId    the item UUID
     * @param request   optional notes body
     * @return 204 No Content on success
     */
    @PutMapping("/items/{itemId}/confirm")
    @PreAuthorize("hasAnyRole('DOCTOR', 'ADMIN')")
    public ResponseEntity<Void> confirmItem(
            @PathVariable UUID patientId,
            @PathVariable UUID itemId,
            @RequestBody(required = false) ConfirmWorkupItemRequest request) {
        UUID tenantId = TenantContextHolder.requireCurrentTenant().value();
        UUID doctorId = extractAuthenticatedUserId();
        String notes = request != null ? request.notes() : null;
        confirmItemUseCase.execute(patientId, itemId, doctorId, tenantId, notes);
        return ResponseEntity.noContent().build();
    }

    private UUID extractAuthenticatedUserId() {
        var auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || !auth.isAuthenticated()) {
            throw new IllegalStateException("No authenticated user in security context");
        }
        return UUID.fromString(auth.getName());
    }
}
