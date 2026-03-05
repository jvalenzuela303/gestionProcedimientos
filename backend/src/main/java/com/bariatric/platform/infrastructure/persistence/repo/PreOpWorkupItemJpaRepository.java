package com.bariatric.platform.infrastructure.persistence.repo;

import com.bariatric.platform.infrastructure.persistence.entity.PreOpWorkupItemEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Spring Data JPA repository for pre-op workup items.
 */
public interface PreOpWorkupItemJpaRepository
        extends JpaRepository<PreOpWorkupItemEntity, UUID> {

    /**
     * Finds all items for a patient within a clinical center, ordered by sort_order.
     */
    List<PreOpWorkupItemEntity> findByPatientIdAndClinicalCenterIdOrderBySortOrderAsc(
            UUID patientId, UUID clinicalCenterId);

    /**
     * Finds a specific item ensuring it belongs to the given tenant.
     */
    Optional<PreOpWorkupItemEntity> findByIdAndClinicalCenterId(UUID id, UUID clinicalCenterId);
}
