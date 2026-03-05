package com.bariatric.platform.infrastructure.persistence.repo;

import com.bariatric.platform.infrastructure.persistence.entity.UserEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Spring Data JPA repository for UserEntity.
 *
 * // SECURITY: findByUsername is used for authentication — must return empty for unknown users
 *   (not throw exception) to prevent username enumeration via timing attacks
 */
public interface UserJpaRepository extends JpaRepository<UserEntity, UUID> {

    /**
     * Finds a user by their username (typically email address).
     * Returns empty Optional if no user exists — never throws.
     *
     * @param username the username to look up
     * @return Optional containing the user if found
     */
    Optional<UserEntity> findByUsername(String username);

    /**
     * Finds the primary clinical center assignment for a user.
     * Used during login to determine the default tenant for the JWT.
     *
     * @param userId the user's UUID
     * @return Optional containing the clinical center UUID if assigned
     */
    @Query(value = """
           SELECT dca.clinical_center_id FROM doctor_center_assignments dca
           WHERE dca.doctor_id = :userId
           AND dca.is_active = true
           ORDER BY dca.assigned_at ASC
           LIMIT 1
           """, nativeQuery = true)
    Optional<UUID> findPrimaryClinicalCenter(@Param("userId") UUID userId);

    /**
     * Returns any active clinical center — used as a fallback for ADMIN users
     * who are not directly assigned to a specific center.
     *
     * @return Optional containing any active clinical center UUID
     */
    @Query(value = """
           SELECT cc.id FROM clinical_centers cc
           WHERE cc.is_active = true
           ORDER BY cc.created_at ASC
           LIMIT 1
           """, nativeQuery = true)
    Optional<UUID> findAnyActiveClinicalCenter();

    /**
     * Returns all active doctors assigned to the given clinical center.
     * Returns Object[] rows: [0]=UUID id, [1]=String username
     *
     * @param clinicalCenterId the tenant UUID to scope the query
     * @return list of Object[] rows containing doctor id and username
     */
    @Query(value = """
            SELECT u.id, u.username
            FROM users u
            JOIN user_roles ur ON u.id = ur.user_id
            JOIN doctor_center_assignments dca ON u.id = dca.doctor_id
            WHERE ur.role = 'DOCTOR'
              AND dca.clinical_center_id = :clinicalCenterId
              AND dca.is_active = true
              AND u.is_active = true
            ORDER BY u.username
            """, nativeQuery = true)
    List<Object[]> findActiveDoctorsByClinicalCenter(@Param("clinicalCenterId") UUID clinicalCenterId);
}
