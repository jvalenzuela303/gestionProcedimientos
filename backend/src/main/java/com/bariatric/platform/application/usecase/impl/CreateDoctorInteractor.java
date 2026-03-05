package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.request.CreateDoctorRequest;
import com.bariatric.platform.application.dto.response.DoctorProfileResponse;
import com.bariatric.platform.infrastructure.persistence.entity.UserEntity;
import com.bariatric.platform.infrastructure.persistence.repo.UserJpaRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Set;
import java.util.UUID;

/**
 * Interactor for creating new doctor user accounts via the admin API.
 *
 * <p>Performs:
 * <ol>
 *   <li>BCrypt-hash the provided password (cost 12)</li>
 *   <li>Create a UserEntity with DOCTOR role</li>
 *   <li>Set display_name, specialty, email via JDBC (columns added in V17)</li>
 *   <li>Optionally create a doctor_center_assignments row if initialCenterId is provided</li>
 * </ol>
 *
 * <p>This interactor is a plain Java class wired in {@code ApplicationConfig} —
 * no Spring @Service annotation, in line with hexagonal architecture conventions.
 *
 * // SECURITY: Password is never stored or logged in plaintext
 * // COMPLIANCE: HIPAA 45 CFR §164.312(d) — Person authentication: unique credentials per user
 */
public class CreateDoctorInteractor {

    private static final Logger log = LoggerFactory.getLogger(CreateDoctorInteractor.class);

    private final UserJpaRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final JdbcTemplate jdbcTemplate;

    public CreateDoctorInteractor(UserJpaRepository userRepository,
                                   PasswordEncoder passwordEncoder,
                                   JdbcTemplate jdbcTemplate) {
        this.userRepository = userRepository;
        this.passwordEncoder = passwordEncoder;
        this.jdbcTemplate = jdbcTemplate;
    }

    /**
     * Creates a new doctor account and optionally assigns them to an initial clinical center.
     *
     * @param request the doctor creation request with email, password, and optional center
     * @return the created doctor's profile response
     * @throws IllegalArgumentException if a user with the given email already exists
     */
    @Transactional
    public DoctorProfileResponse create(CreateDoctorRequest request) {
        // Check for duplicate email — username is email in this platform
        if (userRepository.findByUsername(request.email()).isPresent()) {
            throw new IllegalArgumentException("A user with email '" + request.email() + "' already exists");
        }

        // Create UserEntity with DOCTOR role
        // SECURITY: Password hashed with BCrypt cost 12 — raw value never persisted
        UserEntity user = new UserEntity();
        user.setId(UUID.randomUUID());
        user.setUsername(request.email());
        user.setPasswordHash(passwordEncoder.encode(request.password()));
        user.setRoles(Set.of(UserEntity.Role.DOCTOR));
        user.setActive(true);
        user.setCreatedAt(Instant.now());
        user.setUpdatedAt(Instant.now());

        UserEntity saved = userRepository.save(user);

        // Set profile columns added in V17 via JDBC UPDATE
        // Using JDBC to avoid loading then re-saving the entity with JPA's change detection
        String displayName = request.displayName() != null ? request.displayName() : request.email();
        jdbcTemplate.update(
                "UPDATE users SET display_name = ?, specialty = ?, email = ? WHERE id = ?::uuid",
                displayName,
                request.specialty(),
                request.email(),
                saved.getId().toString()
        );

        // Optionally assign to initial center
        if (request.initialCenterId() != null) {
            createCenterAssignment(saved.getId(), request.initialCenterId(), LocalDate.now(), null);
        }

        log.info("Doctor account created: userId={}", saved.getId());

        return buildResponse(saved.getId(), request.email(), displayName, request.specialty(),
                true, request.initialCenterId());
    }

    private void createCenterAssignment(UUID doctorId, UUID centerId,
                                         LocalDate effectiveFrom, LocalDate effectiveTo) {
        // Guard against duplicate active assignment
        Integer existingCount = jdbcTemplate.queryForObject(
                """
                SELECT COUNT(*) FROM doctor_center_assignments
                WHERE doctor_id = ?::uuid AND clinical_center_id = ?::uuid AND is_active = true
                """,
                Integer.class,
                doctorId.toString(),
                centerId.toString()
        );
        if (existingCount != null && existingCount > 0) {
            log.info("Doctor {} already has an active assignment to center {} — skipping", doctorId, centerId);
            return;
        }

        jdbcTemplate.update(
                """
                INSERT INTO doctor_center_assignments
                    (doctor_id, clinical_center_id, is_active, assigned_at, effective_from, effective_to)
                VALUES
                    (?::uuid, ?::uuid, true, NOW(), ?, ?)
                """,
                doctorId.toString(),
                centerId.toString(),
                effectiveFrom,
                effectiveTo
        );
    }

    private DoctorProfileResponse buildResponse(UUID userId, String email, String displayName,
                                                 String specialty, boolean isActive,
                                                 UUID initialCenterId) {
        List<DoctorProfileResponse.CenterAssignmentInfo> centers = List.of();
        if (initialCenterId != null) {
            // Fetch center name
            String centerName = fetchCenterName(initialCenterId);
            centers = List.of(new DoctorProfileResponse.CenterAssignmentInfo(
                    initialCenterId.toString(),
                    centerName,
                    true,
                    LocalDate.now().toString(),
                    null
            ));
        }
        return new DoctorProfileResponse(
                userId.toString(),
                email,
                displayName,
                specialty,
                isActive,
                centers
        );
    }

    private String fetchCenterName(UUID centerId) {
        try {
            String name = jdbcTemplate.queryForObject(
                    "SELECT name FROM clinical_centers WHERE id = ?::uuid",
                    String.class,
                    centerId.toString()
            );
            return name != null ? name : centerId.toString();
        } catch (Exception e) {
            return centerId.toString();
        }
    }
}
