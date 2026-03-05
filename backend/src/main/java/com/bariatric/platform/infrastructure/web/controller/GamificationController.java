package com.bariatric.platform.infrastructure.web.controller;

import com.bariatric.platform.application.dto.response.GamificationResponse;
import com.bariatric.platform.application.usecase.AddGamificationPointsUseCase;
import com.bariatric.platform.application.usecase.GetGamificationProfileUseCase;
import com.bariatric.platform.domain.model.gamification.GamificationEvent;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.UUID;

/**
 * REST controller for the gamification program endpoints.
 *
 * <p>Exposes two endpoints:
 * <ul>
 *   <li>GET /api/v1/patients/{id}/gamification — retrieve patient's current gamification profile</li>
 *   <li>POST /api/v1/patients/{id}/gamification/events — record a new gamification event</li>
 * </ul>
 *
 * <p>All endpoints require authentication and tenant isolation from JWT claims.
 * The GET endpoint is accessible to DOCTOR and NURSE roles; the POST is restricted
 * to DOCTOR, NURSE, and SYSTEM roles (for automated scheduler-driven events).
 *
 * // COMPLIANCE: HIPAA — Response contains no PHI. Patient identified by synthetic UUID only.
 * // SECURITY: Tenant isolation is enforced at the use case layer via TenantContextHolder.
 */
@RestController
@RequestMapping("/api/v1/patients/{patientId}/gamification")
public class GamificationController {

    private final AddGamificationPointsUseCase addGamificationPointsUseCase;
    private final GetGamificationProfileUseCase getGamificationProfileUseCase;

    public GamificationController(AddGamificationPointsUseCase addGamificationPointsUseCase,
                                   GetGamificationProfileUseCase getGamificationProfileUseCase) {
        this.addGamificationPointsUseCase = addGamificationPointsUseCase;
        this.getGamificationProfileUseCase = getGamificationProfileUseCase;
    }

    /**
     * Retrieves the full gamification profile for a patient.
     *
     * <p>Returns the current tier, total points, streak, badges, and recent event feed.
     * Safe to cache on the API gateway for up to 60 seconds.
     *
     * @param patientId the patient's UUID (path variable)
     * @return 200 with the gamification profile, 404 if patient not found
     */
    @GetMapping
    @PreAuthorize("hasAnyRole('DOCTOR', 'NURSE', 'COORDINATOR', 'PATIENT')")
    public ResponseEntity<GamificationResponse> getProfile(
            @PathVariable UUID patientId) {
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        GamificationResponse response = getGamificationProfileUseCase.getProfile(
                PatientId.of(patientId), tenantId);
        return ResponseEntity.ok(response);
    }

    /**
     * Records a new gamification engagement event for a patient and awards points.
     *
     * <p>Returns the updated gamification profile, including whether a tier advancement
     * occurred (used by the mobile app to trigger celebration animations).
     *
     * @param patientId the patient's UUID (path variable)
     * @param request   the event registration request body
     * @return 200 with the updated gamification profile
     */
    @PostMapping("/events")
    @PreAuthorize("hasAnyRole('DOCTOR', 'NURSE', 'COORDINATOR', 'SYSTEM')")
    public ResponseEntity<GamificationResponse> recordEvent(
            @PathVariable UUID patientId,
            @RequestBody @Valid GamificationEventRequest request) {
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        UUID awardedBy = extractAuthenticatedUserId();

        GamificationResponse response = addGamificationPointsUseCase.awardPoints(
                PatientId.of(patientId),
                tenantId,
                request.eventType(),
                request.referenceId(),
                awardedBy);

        return ResponseEntity.ok(response);
    }

    // -------------------------------------------------------------------------
    // Request DTO
    // -------------------------------------------------------------------------

    /**
     * Request body for registering a gamification event.
     *
     * @param eventType   the type of engagement event that occurred
     * @param referenceId optional UUID of the entity that triggered this event
     *                    (appointment UUID, photo UUID, milestone ID, etc.)
     */
    public record GamificationEventRequest(
            @NotNull GamificationEvent eventType,
            UUID referenceId
    ) {}

    // -------------------------------------------------------------------------
    // Private helpers
    // -------------------------------------------------------------------------

    private UUID extractAuthenticatedUserId() {
        var authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null || !authentication.isAuthenticated()) {
            throw new IllegalStateException("No authenticated user in security context");
        }
        return UUID.fromString(authentication.getName());
    }
}
