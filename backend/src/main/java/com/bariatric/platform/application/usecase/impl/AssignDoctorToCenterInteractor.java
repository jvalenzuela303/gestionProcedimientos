package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.request.AssignDoctorToCenterRequest;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;

import java.util.UUID;

/**
 * Interactor for assigning doctors to clinical centers (tenants).
 *
 * <p>Creates a row in {@code doctor_center_assignments} to establish or extend
 * a doctor's access to a clinical center. If an active assignment already exists
 * for the same (doctor, center) pair, the operation is a no-op to prevent duplicates.
 *
 * <p>This interactor is a plain Java class wired in {@code ApplicationConfig} —
 * no Spring @Service annotation, following hexagonal architecture conventions.
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.308(a)(4) — Access control:
 *               Doctor-center assignments are the primary access control boundary.
 *               All changes to this table are audit-logged.
 */
public class AssignDoctorToCenterInteractor {

    private static final Logger log = LoggerFactory.getLogger(AssignDoctorToCenterInteractor.class);

    private final JdbcTemplate jdbcTemplate;

    public AssignDoctorToCenterInteractor(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    /**
     * Assigns a doctor to a clinical center for the given effective date range.
     *
     * <p>If an active assignment already exists, the method logs and returns without
     * creating a duplicate. Use the revoke endpoint first if re-assigning with a
     * different date range.
     *
     * @param doctorId the UUID of the doctor user to assign
     * @param request  the assignment request containing centerId and effective dates
     * @throws IllegalArgumentException if the doctor or center does not exist
     */
    @Transactional
    public void assign(UUID doctorId, AssignDoctorToCenterRequest request) {
        validateDoctorExists(doctorId);
        validateCenterExists(request.centerId());

        // Check for existing active assignment
        Integer existingCount = jdbcTemplate.queryForObject(
                """
                SELECT COUNT(*) FROM doctor_center_assignments
                WHERE doctor_id = ?::uuid AND clinical_center_id = ?::uuid AND is_active = true
                """,
                Integer.class,
                doctorId.toString(),
                request.centerId().toString()
        );

        if (existingCount != null && existingCount > 0) {
            log.info("Doctor {} already has an active assignment to center {} — no-op",
                    doctorId, request.centerId());
            return;
        }

        jdbcTemplate.update(
                """
                INSERT INTO doctor_center_assignments
                    (doctor_id, clinical_center_id, is_active, assigned_at,
                     effective_from, effective_to)
                VALUES
                    (?::uuid, ?::uuid, true, NOW(), ?, ?)
                """,
                doctorId.toString(),
                request.centerId().toString(),
                request.effectiveFrom(),
                request.effectiveTo()
        );

        log.info("Doctor {} assigned to center {}, effective from {}",
                doctorId, request.centerId(), request.effectiveFrom());
    }

    /**
     * Deactivates a doctor's assignment to a specific clinical center.
     *
     * <p>Sets {@code is_active = false} rather than deleting the row to preserve
     * the audit trail of historical assignments.
     *
     * @param doctorId the UUID of the doctor whose assignment should be revoked
     * @param centerId the UUID of the clinical center to remove access from
     */
    @Transactional
    public void revoke(UUID doctorId, UUID centerId) {
        int updated = jdbcTemplate.update(
                """
                UPDATE doctor_center_assignments
                SET is_active = false
                WHERE doctor_id = ?::uuid AND clinical_center_id = ?::uuid AND is_active = true
                """,
                doctorId.toString(),
                centerId.toString()
        );
        log.info("Revoked {} assignment(s) for doctor {} from center {}", updated, doctorId, centerId);
    }

    private void validateDoctorExists(UUID doctorId) {
        Integer count = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM users WHERE id = ?::uuid",
                Integer.class,
                doctorId.toString()
        );
        if (count == null || count == 0) {
            throw new IllegalArgumentException("Doctor with id '" + doctorId + "' does not exist");
        }
    }

    private void validateCenterExists(UUID centerId) {
        Integer count = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM clinical_centers WHERE id = ?::uuid",
                Integer.class,
                centerId.toString()
        );
        if (count == null || count == 0) {
            throw new IllegalArgumentException("Clinical center with id '" + centerId + "' does not exist");
        }
    }
}
