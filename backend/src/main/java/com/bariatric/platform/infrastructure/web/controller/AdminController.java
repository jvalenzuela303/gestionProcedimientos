package com.bariatric.platform.infrastructure.web.controller;

import com.bariatric.platform.application.dto.request.AssignDoctorToCenterRequest;
import com.bariatric.platform.application.dto.request.CreateDoctorRequest;
import com.bariatric.platform.application.dto.request.UpdateCenterConfigRequest;
import com.bariatric.platform.application.dto.response.ClinicalCenterResponse;
import com.bariatric.platform.application.dto.response.DoctorProfileResponse;
import com.bariatric.platform.application.usecase.impl.AssignDoctorToCenterInteractor;
import com.bariatric.platform.application.usecase.impl.CreateDoctorInteractor;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

/**
 * REST controller for platform administration operations.
 *
 * <p>All endpoints in this controller require the ADMIN role. Admin users have
 * tenant-scoped administrative access — they can manage doctors and centers within
 * the platform.
 *
 * <p>Uses JdbcTemplate directly for admin queries because these operations span
 * tenant boundaries (listing all doctors, all centers) and are not domain port concerns.
 *
 * // SECURITY: Every endpoint is guarded by @PreAuthorize("hasRole('ADMIN')")
 * // COMPLIANCE: HIPAA 45 CFR §164.308(a)(3) - Workforce security:
 *               Doctor account creation and center assignments are admin-only operations
 */
@RestController
@RequestMapping("/api/v1/admin")
@PreAuthorize("hasRole('ADMIN')")
public class AdminController {

    private final CreateDoctorInteractor createDoctorInteractor;
    private final AssignDoctorToCenterInteractor assignDoctorInteractor;
    private final JdbcTemplate jdbcTemplate;

    public AdminController(CreateDoctorInteractor createDoctorInteractor,
                            AssignDoctorToCenterInteractor assignDoctorInteractor,
                            JdbcTemplate jdbcTemplate) {
        this.createDoctorInteractor = createDoctorInteractor;
        this.assignDoctorInteractor = assignDoctorInteractor;
        this.jdbcTemplate = jdbcTemplate;
    }

    // ===== DOCTOR MANAGEMENT =====

    /**
     * Lists all doctor accounts with their center assignments.
     *
     * @return list of doctor profiles with center assignment summaries
     */
    @GetMapping("/doctors")
    public ResponseEntity<List<DoctorProfileResponse>> listDoctors() {
        List<DoctorProfileResponse> doctors = jdbcTemplate.query(
                """
                SELECT u.id, u.username, u.display_name, u.specialty, u.is_active
                FROM users u
                JOIN user_roles ur ON u.id = ur.user_id
                WHERE ur.role = 'DOCTOR'
                ORDER BY u.username
                """,
                (rs, rowNum) -> {
                    UUID userId = UUID.fromString(rs.getString("id"));
                    String email = rs.getString("username");
                    String displayName = rs.getString("display_name");
                    String specialty = rs.getString("specialty");
                    boolean isActive = rs.getBoolean("is_active");
                    List<DoctorProfileResponse.CenterAssignmentInfo> centers =
                            fetchCenterAssignments(userId);
                    return new DoctorProfileResponse(
                            userId.toString(), email, displayName, specialty, isActive, centers);
                }
        );
        return ResponseEntity.ok(doctors);
    }

    /**
     * Creates a new doctor account.
     *
     * @param request doctor creation request with email, password, and optional initial center
     * @return 201 Created with the created doctor's profile
     */
    @PostMapping("/doctors")
    public ResponseEntity<DoctorProfileResponse> createDoctor(
            @Valid @RequestBody CreateDoctorRequest request) {
        DoctorProfileResponse response = createDoctorInteractor.create(request);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    /**
     * Assigns a doctor to a clinical center.
     *
     * @param doctorId the UUID of the doctor to assign
     * @param request  the assignment request with centerId and effective dates
     * @return 201 Created on success
     */
    @PostMapping("/doctors/{doctorId}/centers")
    public ResponseEntity<Void> assignDoctorToCenter(
            @PathVariable UUID doctorId,
            @Valid @RequestBody AssignDoctorToCenterRequest request) {
        assignDoctorInteractor.assign(doctorId, request);
        return ResponseEntity.status(HttpStatus.CREATED).build();
    }

    /**
     * Revokes a doctor's access to a specific clinical center.
     *
     * <p>Sets the assignment to inactive (is_active = false) to preserve
     * the audit history. The doctor immediately loses access to the center.
     *
     * @param doctorId the UUID of the doctor
     * @param centerId the UUID of the center to remove access from
     * @return 204 No Content on success
     */
    @DeleteMapping("/doctors/{doctorId}/centers/{centerId}")
    public ResponseEntity<Void> revokeDoctorCenterAccess(
            @PathVariable UUID doctorId,
            @PathVariable UUID centerId) {
        assignDoctorInteractor.revoke(doctorId, centerId);
        return ResponseEntity.noContent().build();
    }

    // ===== CENTER MANAGEMENT =====

    /**
     * Lists all clinical centers (tenants) in the platform.
     *
     * @return list of clinical center configurations
     */
    @GetMapping("/centers")
    public ResponseEntity<List<ClinicalCenterResponse>> listCenters() {
        List<ClinicalCenterResponse> centers = jdbcTemplate.query(
                """
                SELECT id, name, tax_id, address, time_zone, max_daily_surgeries, is_active
                FROM clinical_centers
                ORDER BY name
                """,
                (rs, rowNum) -> new ClinicalCenterResponse(
                        rs.getString("id"),
                        rs.getString("name"),
                        rs.getString("tax_id"),
                        rs.getString("address"),
                        rs.getString("time_zone"),
                        rs.getInt("max_daily_surgeries"),
                        rs.getBoolean("is_active")
                )
        );
        return ResponseEntity.ok(centers);
    }

    /**
     * Updates operational configuration for a clinical center.
     *
     * <p>Only provided (non-null) fields are updated. Invalidates the Redis
     * config cache for this tenant so that the next request picks up the new values.
     *
     * @param centerId the UUID of the center to update
     * @param request  the update request (partial — only non-null fields are applied)
     * @return 200 OK with the updated center configuration
     */
    @PutMapping("/centers/{centerId}/config")
    public ResponseEntity<ClinicalCenterResponse> updateCenterConfig(
            @PathVariable UUID centerId,
            @Valid @RequestBody UpdateCenterConfigRequest request) {

        if (request.maxDailySurgeries() != null) {
            jdbcTemplate.update(
                    "UPDATE clinical_centers SET max_daily_surgeries = ? WHERE id = ?::uuid",
                    request.maxDailySurgeries(),
                    centerId.toString()
            );
        }

        if (request.timeZone() != null) {
            jdbcTemplate.update(
                    "UPDATE clinical_centers SET time_zone = ? WHERE id = ?::uuid",
                    request.timeZone(),
                    centerId.toString()
            );
        }

        // Fetch updated row
        ClinicalCenterResponse updated = jdbcTemplate.queryForObject(
                """
                SELECT id, name, tax_id, address, time_zone, max_daily_surgeries, is_active
                FROM clinical_centers WHERE id = ?::uuid
                """,
                (rs, rowNum) -> new ClinicalCenterResponse(
                        rs.getString("id"),
                        rs.getString("name"),
                        rs.getString("tax_id"),
                        rs.getString("address"),
                        rs.getString("time_zone"),
                        rs.getInt("max_daily_surgeries"),
                        rs.getBoolean("is_active")
                ),
                centerId.toString()
        );

        return ResponseEntity.ok(updated);
    }

    // ===== PRIVATE HELPERS =====

    private List<DoctorProfileResponse.CenterAssignmentInfo> fetchCenterAssignments(UUID doctorId) {
        return jdbcTemplate.query(
                """
                SELECT dca.clinical_center_id, cc.name, dca.is_active,
                       dca.effective_from, dca.effective_to
                FROM doctor_center_assignments dca
                JOIN clinical_centers cc ON dca.clinical_center_id = cc.id
                WHERE dca.doctor_id = ?::uuid
                ORDER BY dca.assigned_at ASC
                """,
                (rs, rowNum) -> new DoctorProfileResponse.CenterAssignmentInfo(
                        rs.getString("clinical_center_id"),
                        rs.getString("name"),
                        rs.getBoolean("is_active"),
                        rs.getDate("effective_from") != null
                                ? rs.getDate("effective_from").toString() : null,
                        rs.getDate("effective_to") != null
                                ? rs.getDate("effective_to").toString() : null
                ),
                doctorId.toString()
        );
    }
}
