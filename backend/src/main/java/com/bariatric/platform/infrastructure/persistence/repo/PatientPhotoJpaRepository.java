package com.bariatric.platform.infrastructure.persistence.repo;

import com.bariatric.platform.infrastructure.persistence.entity.PatientPhotoEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

/**
 * Spring Data JPA repository for PatientPhotoEntity.
 *
 * // SECURITY: All query methods include clinicalCenterId — tenant isolation enforced
 */
public interface PatientPhotoJpaRepository extends JpaRepository<PatientPhotoEntity, UUID> {

    /**
     * Retrieves all progress photos for a patient within a clinical center,
     * ordered by the time the photo was taken (most recent first).
     *
     * @param patientId        the synthetic patient UUID
     * @param clinicalCenterId the tenant UUID — MANDATORY for data isolation
     * @return list of photo entities ordered by takenAt descending
     */
    List<PatientPhotoEntity> findByPatientIdAndClinicalCenterIdOrderByTakenAtDesc(
            UUID patientId, UUID clinicalCenterId);
}
